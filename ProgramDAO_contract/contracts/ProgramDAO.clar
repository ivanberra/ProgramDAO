;; title: ProgramDAO
;; version: 1.0.0
;; summary: Decentralized voting contract for academic program approval
;; description: Multi-stakeholder voting system for transparent accreditation decision recording

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROGRAM-NOT-FOUND (err u101))
(define-constant ERR-PROGRAM-ALREADY-EXISTS (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-VOTING-CLOSED (err u104))
(define-constant ERR-INVALID-STAKEHOLDER (err u105))
(define-constant ERR-PROGRAM-FINALIZED (err u106))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Stakeholder types with different voting weights
(define-constant STAKEHOLDER-FACULTY u1)
(define-constant STAKEHOLDER-ADMIN u2)
(define-constant STAKEHOLDER-INDUSTRY u3)
(define-constant STAKEHOLDER-STUDENT u4)

;; Voting thresholds (percentages)
(define-constant APPROVAL-THRESHOLD u60) ;; 60% approval needed

;; Data structure for academic programs
(define-map programs
    { program-id: uint }
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        created-at: uint,
        voting-deadline: uint,
        is-active: bool,
        is-finalized: bool,
        total-votes-for: uint,
        total-votes-against: uint,
        total-weighted-votes-for: uint,
        total-weighted-votes-against: uint
    }
)

;; Track stakeholder registrations
(define-map stakeholders
    { address: principal }
    {
        stakeholder-type: uint,
        voting-weight: uint,
        is-active: bool,
        registered-at: uint
    }
)

;; Track individual votes
(define-map votes
    { program-id: uint, voter: principal }
    {
        vote-for: bool,
        voted-at: uint,
        stakeholder-type: uint
    }
)

;; Program counter
(define-data-var program-counter uint u0)

;; Get stakeholder voting weight based on type
(define-private (get-voting-weight (stakeholder-type uint))
    (if (is-eq stakeholder-type STAKEHOLDER-FACULTY)
        u3
        (if (is-eq stakeholder-type STAKEHOLDER-ADMIN)
            u3
            (if (is-eq stakeholder-type STAKEHOLDER-INDUSTRY)
                u2
                u1  ;; STAKEHOLDER-STUDENT
            )
        )
    )
)

;; Register a new stakeholder (only contract owner can register)
(define-public (register-stakeholder (address principal) (stakeholder-type uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (or
            (is-eq stakeholder-type STAKEHOLDER-FACULTY)
            (is-eq stakeholder-type STAKEHOLDER-ADMIN)
            (is-eq stakeholder-type STAKEHOLDER-INDUSTRY)
            (is-eq stakeholder-type STAKEHOLDER-STUDENT)
        ) ERR-INVALID-STAKEHOLDER)
        (ok (map-set stakeholders
            { address: address }
            {
                stakeholder-type: stakeholder-type,
                voting-weight: (get-voting-weight stakeholder-type),
                is-active: true,
                registered-at: stacks-block-height
            }
        ))
    )
)

;; Deactivate a stakeholder
(define-public (deactivate-stakeholder (address principal))
    (let ((stakeholder (unwrap! (map-get? stakeholders { address: address }) ERR-INVALID-STAKEHOLDER)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (ok (map-set stakeholders
            { address: address }
            (merge stakeholder { is-active: false })
        ))
    )
)

;; Propose a new academic program
(define-public (propose-program
    (name (string-ascii 100))
    (description (string-ascii 500))
    (voting-duration uint))
    (let
        (
            (program-id (+ (var-get program-counter) u1))
            (stakeholder (unwrap! (map-get? stakeholders { address: tx-sender }) ERR-INVALID-STAKEHOLDER))
        )
        (asserts! (get is-active stakeholder) ERR-NOT-AUTHORIZED)
        (map-set programs
            { program-id: program-id }
            {
                name: name,
                description: description,
                proposer: tx-sender,
                created-at: stacks-block-height,
                voting-deadline: (+ stacks-block-height voting-duration),
                is-active: true,
                is-finalized: false,
                total-votes-for: u0,
                total-votes-against: u0,
                total-weighted-votes-for: u0,
                total-weighted-votes-against: u0
            }
        )
        (var-set program-counter program-id)
        (ok program-id)
    )
)

;; Cast a vote on a program
(define-public (cast-vote (program-id uint) (vote-for bool))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
            (stakeholder (unwrap! (map-get? stakeholders { address: tx-sender }) ERR-INVALID-STAKEHOLDER))
            (existing-vote (map-get? votes { program-id: program-id, voter: tx-sender }))
        )
        ;; Validations
        (asserts! (get is-active stakeholder) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active program) ERR-VOTING-CLOSED)
        (asserts! (< stacks-block-height (get voting-deadline program)) ERR-VOTING-CLOSED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (not (get is-finalized program)) ERR-PROGRAM-FINALIZED)

        ;; Record the vote
        (map-set votes
            { program-id: program-id, voter: tx-sender }
            {
                vote-for: vote-for,
                voted-at: stacks-block-height,
                stakeholder-type: (get stakeholder-type stakeholder)
            }
        )

        ;; Update vote tallies
        (if vote-for
            (map-set programs
                { program-id: program-id }
                (merge program {
                    total-votes-for: (+ (get total-votes-for program) u1),
                    total-weighted-votes-for: (+ (get total-weighted-votes-for program) (get voting-weight stakeholder))
                })
            )
            (map-set programs
                { program-id: program-id }
                (merge program {
                    total-votes-against: (+ (get total-votes-against program) u1),
                    total-weighted-votes-against: (+ (get total-weighted-votes-against program) (get voting-weight stakeholder))
                })
            )
        )
        (ok true)
    )
)

;; Finalize a program vote (can be called by anyone after deadline)
(define-public (finalize-program (program-id uint))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
            (total-weighted-votes (+ (get total-weighted-votes-for program) (get total-weighted-votes-against program)))
        )
        (asserts! (>= stacks-block-height (get voting-deadline program)) ERR-VOTING-CLOSED)
        (asserts! (not (get is-finalized program)) ERR-PROGRAM-FINALIZED)

        (ok (map-set programs
            { program-id: program-id }
            (merge program {
                is-active: false,
                is-finalized: true
            })
        ))
    )
)

;; Read-only function: Get program details
(define-read-only (get-program (program-id uint))
    (map-get? programs { program-id: program-id })
)

;; Read-only function: Get stakeholder details
(define-read-only (get-stakeholder (address principal))
    (map-get? stakeholders { address: address })
)

;; Read-only function: Get vote details
(define-read-only (get-vote (program-id uint) (voter principal))
    (map-get? votes { program-id: program-id, voter: voter })
)

;; Read-only function: Check if program is approved
(define-read-only (is-program-approved (program-id uint))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) (err false)))
            (total-weighted-votes (+ (get total-weighted-votes-for program) (get total-weighted-votes-against program)))
        )
        (if (is-eq total-weighted-votes u0)
            (ok false)
            (ok (>=
                (* (get total-weighted-votes-for program) u100)
                (* total-weighted-votes APPROVAL-THRESHOLD)
            ))
        )
    )
)

;; Read-only function: Get current program counter
(define-read-only (get-program-counter)
    (ok (var-get program-counter))
)

;; Read-only function: Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Read-only function: Calculate voting results
(define-read-only (get-voting-results (program-id uint))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) (err "Program not found")))
            (total-weighted-votes (+ (get total-weighted-votes-for program) (get total-weighted-votes-against program)))
            (approval-percentage (if (is-eq total-weighted-votes u0)
                u0
                (/ (* (get total-weighted-votes-for program) u100) total-weighted-votes)
            ))
        )
        (ok {
            total-votes-for: (get total-votes-for program),
            total-votes-against: (get total-votes-against program),
            total-weighted-votes-for: (get total-weighted-votes-for program),
            total-weighted-votes-against: (get total-weighted-votes-against program),
            approval-percentage: approval-percentage,
            is-approved: (>= approval-percentage APPROVAL-THRESHOLD),
            is-finalized: (get is-finalized program)
        })
    )
)

;; Admin function: Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)
