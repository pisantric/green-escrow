# Green Escrow

A smart contract for holding carbon credits in escrow with milestone-based release functionality on the Stacks blockchain. This contract enables secure, verifiable carbon credit transactions tied to project completion milestones.

## Overview

Green Escrow provides a trustless escrow mechanism for carbon credit projects. It allows depositors to lock carbon credits that are released to beneficiaries only when specific project milestones are verified and approved by an independent arbiter. This ensures accountability and transparency in carbon offset projects.

## Features

- **Milestone-Based Releases**: Carbon credits are released incrementally as project milestones are completed and verified
- **Three-Party System**: Involves depositor, beneficiary, and arbiter for enhanced trust and verification
- **Escrow Management**: Create, track, and manage multiple escrow agreements with unique identifiers
- **Flexible Milestone Structure**: Add multiple milestones to each escrow with custom credit allocations
- **Status Tracking**: Monitor escrow status (active, completed, refunded) and milestone completion
- **Arbiter Verification**: Independent arbiter verifies milestone completion before credit release
- **Refund Mechanism**: Arbiter-approved refunds for unreleased credits when necessary
- **Transparent Record-Keeping**: All transactions and milestones recorded on-chain with timestamps

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (version 3)
- **Epoch**: Latest
- **Contract Name**: green-escrow

### Data Structures

#### Escrows
Each escrow contains:
- `depositor`: Principal who created and funded the escrow
- `beneficiary`: Principal who receives credits upon milestone completion
- `arbiter`: Principal authorized to verify milestones and approve refunds
- `total-credits`: Total carbon credits held in escrow
- `released-credits`: Credits already released to beneficiary
- `status`: Current status ("active", "completed", or "refunded")
- `created-at`: Block height when escrow was created
- `project-name`: Descriptive name of the carbon credit project (max 100 characters)

#### Milestones
Each milestone contains:
- `description`: Milestone details (max 200 characters)
- `credits-amount`: Number of credits to release upon completion
- `completed`: Boolean indicating milestone completion status
- `verified-at`: Optional block height when milestone was verified

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-escrow
```

2. Navigate to the contract directory:
```bash
cd green-escrow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating an Escrow

```clarity
;; Create an escrow for a reforestation project with 1000 carbon credits
(contract-call? .green-escrow create-escrow
    'ST1BENEFICIARY_ADDRESS      ;; beneficiary
    'ST1ARBITER_ADDRESS           ;; arbiter
    u1000                          ;; total-credits
    "Reforestation Project 2024"   ;; project-name
)
;; Returns: (ok u0) - escrow ID 0
```

### Adding Milestones

```clarity
;; Add first milestone: Land preparation (200 credits)
(contract-call? .green-escrow add-milestone
    u0                                    ;; escrow-id
    "Complete land preparation phase"     ;; description
    u200                                   ;; credits-amount
)

;; Add second milestone: Tree planting (500 credits)
(contract-call? .green-escrow add-milestone
    u0                                    ;; escrow-id
    "Plant 5000 trees"                    ;; description
    u500                                   ;; credits-amount
)

;; Add third milestone: First year survival (300 credits)
(contract-call? .green-escrow add-milestone
    u0                                    ;; escrow-id
    "Verify 90% tree survival rate"       ;; description
    u300                                   ;; credits-amount
)
```

### Verifying and Releasing Milestone

```clarity
;; Arbiter verifies completion of milestone 0 and releases credits
(contract-call? .green-escrow verify-and-release-milestone
    u0    ;; escrow-id
    u0    ;; milestone-id
)
;; Returns: (ok u200) - 200 credits released
```

### Checking Escrow Status

```clarity
;; Get escrow details
(contract-call? .green-escrow get-escrow u0)

;; Get specific milestone
(contract-call? .green-escrow get-milestone u0 u0)

;; Check unreleased credits
(contract-call? .green-escrow get-unreleased-credits u0)

;; Get milestone count
(contract-call? .green-escrow get-milestone-count u0)

;; Check if milestone is completed
(contract-call? .green-escrow is-milestone-completed u0 u0)
```

### Refunding an Escrow

```clarity
;; Arbiter approves refund of unreleased credits to depositor
(contract-call? .green-escrow refund-escrow u0)
;; Returns: (ok <unreleased-amount>)
```

## Contract Functions Documentation

### Public Functions

#### `create-escrow`
Creates a new carbon credit escrow agreement.

**Parameters:**
- `beneficiary` (principal): Address to receive credits upon milestone completion
- `arbiter` (principal): Address authorized to verify milestones
- `total-credits` (uint): Total carbon credits to hold in escrow
- `project-name` (string-ascii 100): Name of the carbon credit project

**Returns:** `(ok uint)` - The newly created escrow ID

**Errors:**
- `ERR-INVALID-AMOUNT (u103)`: Total credits must be greater than 0
- `ERR-ESCROW-ALREADY-EXISTS (u102)`: Escrow ID collision (unlikely)

**Authorization:** Anyone can create an escrow (becomes the depositor)

---

#### `add-milestone`
Adds a milestone to an existing escrow.

**Parameters:**
- `escrow-id` (uint): The escrow to add the milestone to
- `description` (string-ascii 200): Description of the milestone
- `credits-amount` (uint): Credits to release when milestone is verified

**Returns:** `(ok uint)` - The newly created milestone ID

**Errors:**
- `ERR-ESCROW-NOT-FOUND (u101)`: Escrow does not exist
- `ERR-NOT-AUTHORIZED (u100)`: Only depositor can add milestones
- `ERR-INVALID-AMOUNT (u103)`: Credits amount must be > 0 or would exceed total credits

**Authorization:** Only the escrow depositor

---

#### `verify-and-release-milestone`
Verifies milestone completion and releases associated credits.

**Parameters:**
- `escrow-id` (uint): The escrow containing the milestone
- `milestone-id` (uint): The milestone to verify

**Returns:** `(ok uint)` - Amount of credits released

**Errors:**
- `ERR-ESCROW-NOT-FOUND (u101)`: Escrow does not exist
- `ERR-MILESTONE-NOT-FOUND (u107)`: Milestone does not exist
- `ERR-NOT-AUTHORIZED (u100)`: Only arbiter can verify milestones
- `ERR-ESCROW-ALREADY-RELEASED (u105)`: Escrow is not active
- `ERR-MILESTONE-ALREADY-COMPLETED (u108)`: Milestone already verified

**Authorization:** Only the escrow arbiter

**Side Effects:**
- Marks milestone as completed
- Updates released credits count
- Changes escrow status to "completed" if all credits released

---

#### `refund-escrow`
Refunds unreleased credits by changing escrow status to refunded.

**Parameters:**
- `escrow-id` (uint): The escrow to refund

**Returns:** `(ok uint)` - Amount of unreleased credits being refunded

**Errors:**
- `ERR-ESCROW-NOT-FOUND (u101)`: Escrow does not exist
- `ERR-NOT-AUTHORIZED (u100)`: Only arbiter can authorize refunds
- `ERR-ESCROW-ALREADY-REFUNDED (u106)`: Escrow is not active

**Authorization:** Only the escrow arbiter

---

### Read-Only Functions

#### `get-escrow`
Retrieves full escrow details.

**Parameters:**
- `escrow-id` (uint): The escrow ID to query

**Returns:** `(ok {...})` - Escrow data structure

---

#### `get-milestone`
Retrieves milestone details.

**Parameters:**
- `escrow-id` (uint): The escrow ID
- `milestone-id` (uint): The milestone ID

**Returns:** `(ok {...})` - Milestone data structure

---

#### `get-milestone-count`
Returns the number of milestones for an escrow.

**Parameters:**
- `escrow-id` (uint): The escrow ID

**Returns:** `(ok uint)` - Number of milestones

---

#### `get-unreleased-credits`
Calculates remaining unreleased credits.

**Parameters:**
- `escrow-id` (uint): The escrow ID

**Returns:** `(ok uint)` - Unreleased credits amount

---

#### `get-escrow-nonce`
Returns the total number of escrows created.

**Parameters:** None

**Returns:** `(ok uint)` - Current escrow nonce

---

#### `is-milestone-completed`
Checks if a milestone has been completed.

**Parameters:**
- `escrow-id` (uint): The escrow ID
- `milestone-id` (uint): The milestone ID

**Returns:** `(ok bool)` - True if completed, false otherwise

---

## Deployment Guide

### Deploying to Devnet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract green-escrow
```

### Deploying to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

### Deploying to Mainnet

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

**Important:** Mainnet deployments are irreversible. Verify all configurations and test thoroughly on testnet before deploying to mainnet.

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract

```bash
clarinet check
```

### Using the Console

```bash
clarinet console
```

## Security Notes

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk in production environments.

### Security Considerations

1. **Arbiter Trust**: The arbiter has significant power to verify milestones and approve refunds. Choose arbiters carefully and consider multi-sig implementations for production use.

2. **Milestone Validation**: The contract does not validate that total milestone credits equal total escrow credits. Depositors should ensure milestones account for all credits.

3. **Irreversible Actions**: Once a milestone is verified, it cannot be reversed. Arbiters should verify milestone completion thoroughly before approval.

4. **No Native Token Transfer**: This contract tracks carbon credit amounts but does not handle actual token transfers. Integration with a carbon credit token contract (SIP-010) would be required for complete functionality.

5. **Principal Validation**: The contract does not validate that beneficiary and arbiter are different from the depositor. Implement additional checks if required for your use case.

6. **Status Checks**: Always verify escrow status before operations. The contract prevents actions on non-active escrows but users should check status in their applications.

### Best Practices

- **Test Thoroughly**: Use devnet and testnet extensively before mainnet deployment
- **Validate Inputs**: Frontend applications should validate all inputs before contract calls
- **Monitor Events**: Track all escrow and milestone state changes for audit trails
- **Document Milestones**: Provide clear, verifiable milestone descriptions
- **Choose Arbiters Wisely**: Select reputable, independent arbiters for verification
- **Plan Milestone Allocation**: Ensure milestones cover the full escrow amount appropriately

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u101 | ERR-ESCROW-NOT-FOUND | Escrow ID does not exist |
| u102 | ERR-ESCROW-ALREADY-EXISTS | Escrow ID already in use |
| u103 | ERR-INVALID-AMOUNT | Invalid credit amount (must be > 0) |
| u104 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u105 | ERR-ESCROW-ALREADY-RELEASED | Escrow not in active status |
| u106 | ERR-ESCROW-ALREADY-REFUNDED | Escrow already refunded |
| u107 | ERR-MILESTONE-NOT-FOUND | Milestone ID does not exist |
| u108 | ERR-MILESTONE-ALREADY-COMPLETED | Milestone already verified |
| u109 | ERR-INVALID-MILESTONE | Invalid milestone configuration |

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions, issues, or discussions about this contract, please open an issue in the repository.
