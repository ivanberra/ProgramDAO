# ProgramDAO

A decentralized voting contract for academic program approval featuring multi-stakeholder participation and transparent accreditation decision recording on the Stacks blockchain.

## Overview

ProgramDAO is a Clarity smart contract that enables transparent, weighted voting for academic program accreditation decisions. The system supports multiple stakeholder types with different voting weights, ensuring fair representation across faculty, administration, industry partners, and students.

## Features

- **Multi-Stakeholder Voting System**: Support for four distinct stakeholder categories with differentiated voting weights
- **Weighted Vote Calculation**: Votes are weighted based on stakeholder type to ensure balanced decision-making
- **Transparent Vote Tracking**: All votes are recorded immutably on the blockchain
- **Time-Bound Voting Periods**: Configurable voting deadlines for each program proposal
- **Automatic Vote Tallying**: Real-time vote counting with both raw and weighted totals
- **Finalization Mechanism**: Programs can be finalized after voting deadline expires
- **Stakeholder Management**: Contract owner can register and manage stakeholder permissions
- **Approval Threshold**: 60% weighted approval required for program acceptance
- **Comprehensive Query Interface**: Multiple read-only functions for data retrieval

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Stakeholder Types and Voting Weights

| Stakeholder Type | Identifier | Voting Weight |
|-----------------|------------|---------------|
| Faculty         | u1         | 3             |
| Administration  | u2         | 3             |
| Industry        | u3         | 2             |
| Student         | u4         | 1             |

### Constants

- **Approval Threshold**: 60% (weighted votes required for program approval)
- **Error Codes**:
  - `ERR-NOT-AUTHORIZED (u100)`: Unauthorized action attempt
  - `ERR-PROGRAM-NOT-FOUND (u101)`: Program does not exist
  - `ERR-PROGRAM-ALREADY-EXISTS (u102)`: Program ID conflict
  - `ERR-ALREADY-VOTED (u103)`: Duplicate vote attempt
  - `ERR-VOTING-CLOSED (u104)`: Voting period has ended
  - `ERR-INVALID-STAKEHOLDER (u105)`: Invalid stakeholder type or unregistered user
  - `ERR-PROGRAM-FINALIZED (u106)`: Program already finalized

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProgramDAO
```

2. Navigate to the contract directory:
```bash
cd ProgramDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register a Stakeholder

Only the contract owner can register stakeholders:

```clarity
(contract-call? .ProgramDAO register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
;; Registers address as faculty member (type u1, weight 3)
```

### 2. Propose an Academic Program

Any active stakeholder can propose a new program:

```clarity
(contract-call? .ProgramDAO propose-program
    "Master of Science in Computer Science"
    "A comprehensive graduate program focusing on advanced computing concepts, AI, and software engineering"
    u1000) ;; Voting duration in blocks
;; Returns: (ok u1) - program ID
```

### 3. Cast a Vote

Active stakeholders can vote on programs before the deadline:

```clarity
(contract-call? .ProgramDAO cast-vote u1 true)
;; Vote for program ID u1 (true = approve, false = reject)
;; Returns: (ok true)
```

### 4. Finalize a Program

Anyone can finalize a program after the voting deadline:

```clarity
(contract-call? .ProgramDAO finalize-program u1)
;; Closes voting and marks program as finalized
;; Returns: (ok true)
```

### 5. Check Program Approval Status

Query whether a program has been approved:

```clarity
(contract-call? .ProgramDAO is-program-approved u1)
;; Returns: (ok true) or (ok false)
```

### 6. Get Voting Results

Retrieve comprehensive voting statistics:

```clarity
(contract-call? .ProgramDAO get-voting-results u1)
;; Returns detailed voting statistics including percentages
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

**`register-stakeholder`**
```clarity
(define-public (register-stakeholder (address principal) (stakeholder-type uint)))
```
Registers a new stakeholder with specified type. Only callable by contract owner.

**`deactivate-stakeholder`**
```clarity
(define-public (deactivate-stakeholder (address principal)))
```
Deactivates a stakeholder, preventing them from voting. Only callable by contract owner.

#### Program Management

**`propose-program`**
```clarity
(define-public (propose-program
    (name (string-ascii 100))
    (description (string-ascii 500))
    (voting-duration uint)))
```
Creates a new program proposal. Caller must be an active stakeholder. Returns the new program ID.

**`cast-vote`**
```clarity
(define-public (cast-vote (program-id uint) (vote-for bool)))
```
Casts a vote on an active program. Each stakeholder can only vote once per program.

**`finalize-program`**
```clarity
(define-public (finalize-program (program-id uint)))
```
Finalizes a program after the voting deadline has passed. Can be called by anyone.

**`transfer-ownership`**
```clarity
(define-public (transfer-ownership (new-owner principal)))
```
Transfers contract ownership to a new address. Only callable by current owner.

### Read-Only Functions

**`get-program`**
```clarity
(define-read-only (get-program (program-id uint)))
```
Returns complete program details including vote tallies.

**`get-stakeholder`**
```clarity
(define-read-only (get-stakeholder (address principal)))
```
Returns stakeholder information including type, weight, and active status.

**`get-vote`**
```clarity
(define-read-only (get-vote (program-id uint) (voter principal)))
```
Returns vote details for a specific voter on a specific program.

**`is-program-approved`**
```clarity
(define-read-only (is-program-approved (program-id uint)))
```
Returns whether a program has achieved the 60% approval threshold.

**`get-program-counter`**
```clarity
(define-read-only (get-program-counter))
```
Returns the total number of programs created.

**`get-contract-owner`**
```clarity
(define-read-only (get-contract-owner))
```
Returns the current contract owner address.

**`get-voting-results`**
```clarity
(define-read-only (get-voting-results (program-id uint)))
```
Returns comprehensive voting statistics including:
- Total votes for/against
- Weighted votes for/against
- Approval percentage
- Approval status
- Finalization status

## Deployment Guide

### Using Clarinet

1. **Configure deployment settings**:

Edit `ProgramDAO_contract/settings/Devnet.toml` or `Mainnet.toml`:

```toml
[network]
name = "mainnet"

[accounts.deployer]
mnemonic = "your-mnemonic-phrase-here"
```

2. **Deploy to testnet**:
```bash
clarinet integrate
```

3. **Deploy to mainnet**:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply -p <deployment-plan>
```

### Using Hiro Platform

1. Navigate to [Hiro Platform](https://platform.hiro.so/)
2. Create a new project
3. Upload `ProgramDAO.clar`
4. Deploy to desired network
5. Verify contract deployment

### Post-Deployment Steps

1. **Register initial stakeholders**:
```clarity
(contract-call? .ProgramDAO register-stakeholder '<faculty-address> u1)
(contract-call? .ProgramDAO register-stakeholder '<admin-address> u2)
```

2. **Verify deployment**:
```clarity
(contract-call? .ProgramDAO get-contract-owner)
```

3. **Test basic functionality**:
```clarity
(contract-call? .ProgramDAO propose-program "Test Program" "Testing deployment" u100)
```

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner can register/deactivate stakeholders and transfer ownership
- **Stakeholder Verification**: All voting functions require the caller to be a registered, active stakeholder
- **One Vote Per Stakeholder**: The contract prevents duplicate voting through the `ERR-ALREADY-VOTED` check

### Voting Integrity

- **Immutable Votes**: Once cast, votes cannot be changed or deleted
- **Time-Bound Voting**: Votes can only be cast before the voting deadline
- **Transparent Tallying**: All vote counts are publicly visible and verifiable
- **Weighted Democracy**: Stakeholder weights are hardcoded and cannot be manipulated

### Best Practices

1. **Stakeholder Registration**: Carefully verify stakeholder identities before registration
2. **Voting Duration**: Set appropriate voting durations to allow adequate participation
3. **Deadline Monitoring**: Ensure finalization occurs promptly after voting ends
4. **Owner Key Management**: Protect the contract owner's private keys using hardware wallets or multi-sig solutions
5. **Regular Audits**: Monitor stakeholder activity and voting patterns for anomalies

### Known Limitations

- **No Vote Changes**: Stakeholders cannot modify their vote once cast
- **Manual Finalization**: Programs must be manually finalized; there is no automatic finalization
- **No Quorum Requirement**: Programs can be approved regardless of voter turnout
- **Static Weights**: Voting weights are hardcoded and cannot be adjusted without contract upgrade

### Security Considerations

- Ensure proper key management for the contract owner account
- Validate stakeholder addresses before registration to prevent unauthorized access
- Monitor voting activities for unusual patterns that might indicate coordinated manipulation
- Consider implementing a quorum requirement in future versions
- Regular security audits are recommended before production deployment

## Contributing

Contributions are welcome. Please ensure all changes pass `clarinet check` and include appropriate test coverage.

## License

This project is available for academic and educational purposes. Please ensure compliance with relevant academic accreditation regulations in your jurisdiction.

## Support

For questions or issues, please open an issue in the project repository or contact the development team.

## Version History

- **v1.0.0** - Initial release with core voting functionality
  - Multi-stakeholder registration
  - Weighted voting system
  - Program proposal and finalization
  - Comprehensive query interface
