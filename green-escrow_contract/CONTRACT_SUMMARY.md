# Green Escrow Smart Contract

## Overview
The green-escrow contract is a milestone-based escrow system for carbon credits on the Stacks blockchain. It allows a depositor to lock carbon credits that are released to a beneficiary only when project milestones are verified by a trusted arbiter.

## Key Features

### Three-Party System
- **Depositor**: Creates the escrow and defines milestones
- **Beneficiary**: Receives carbon credits when milestones are completed
- **Arbiter**: Trusted third party who verifies milestone completion

### Core Functionality

1. **Create Escrow** (`create-escrow`)
   - Depositor creates an escrow with total carbon credits
   - Specifies beneficiary and arbiter
   - Assigns a project name for identification

2. **Add Milestones** (`add-milestone`)
   - Depositor adds milestones with descriptions
   - Each milestone specifies an amount of credits to release
   - Total milestone credits cannot exceed escrow total

3. **Verify and Release** (`verify-and-release-milestone`)
   - Arbiter verifies completed milestones
   - Automatically releases credits for verified milestones
   - Tracks completion timestamp
   - Auto-completes escrow when all credits released

4. **Refund** (`refund-escrow`)
   - Arbiter can authorize refund of unreleased credits
   - Returns remaining credits to depositor
   - Marks escrow as refunded

### Read-Only Functions
- `get-escrow`: Retrieve escrow details
- `get-milestone`: Get specific milestone information
- `get-milestone-count`: Count milestones for an escrow
- `get-unreleased-credits`: Calculate remaining credits
- `get-escrow-nonce`: Get total number of escrows created
- `is-milestone-completed`: Check if a milestone is done

## Data Structure

### Escrow
- Unique ID (auto-incrementing)
- Depositor, beneficiary, and arbiter principals
- Total credits and released credits tracking
- Status: "active", "completed", or "refunded"
- Creation block height and project name

### Milestone
- Linked to escrow via escrow-id
- Sequential milestone-id
- Description (up to 200 characters)
- Credit amount to release
- Completion status and verification timestamp

## Error Codes
- `u100`: Not authorized
- `u101`: Escrow not found
- `u102`: Escrow already exists
- `u103`: Invalid amount
- `u104`: Insufficient balance
- `u105`: Escrow already released
- `u106`: Escrow already refunded
- `u107`: Milestone not found
- `u108`: Milestone already completed
- `u109`: Invalid milestone

## Usage Example

```clarity
;; 1. Create escrow with 1000 carbon credits
(contract-call? .green-escrow create-escrow 
    'ST2BENEFICIARY 
    'ST3ARBITER 
    u1000 
    "Reforestation Project Alpha")

;; 2. Add milestone (returns milestone-id u0)
(contract-call? .green-escrow add-milestone 
    u0 
    "Plant 500 trees in zone A" 
    u300)

;; 3. Add another milestone (returns milestone-id u1)
(contract-call? .green-escrow add-milestone 
    u0 
    "Plant 500 trees in zone B" 
    u400)

;; 4. Arbiter verifies first milestone
(contract-call? .green-escrow verify-and-release-milestone u0 u0)

;; 5. Check unreleased credits
(contract-call? .green-escrow get-unreleased-credits u0)
;; Returns: u700 (1000 - 300)
```

## Compilation
Contract successfully compiles with Clarinet:
```bash
clarinet check
✔ 1 contract checked
```

## Version
- Clarity Version: 3
- Contract Version: 1.0.0
