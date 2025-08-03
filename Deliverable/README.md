# Deliverable Smart Contract

A comprehensive Clarity smart contract for managing project deliverables on the Stacks blockchain. This contract provides a secure, transparent, and automated system for handling freelance work, project milestones, and service delivery with built-in escrow functionality.

## Overview

The Deliverable Smart Contract enables clients and contractors to engage in trustless work agreements with automated payment release. The contract manages the entire lifecycle of a deliverable from creation to completion, ensuring fair compensation and quality delivery through its built-in escrow system.

### Key Benefits

- **Trustless Transactions**: No need for intermediaries
- **Automated Payments**: STX tokens are automatically released upon approval
- **Transparent Process**: All deliverable states are recorded on-chain
- **Dispute Prevention**: Clear status tracking and submission requirements
- **Flexible Workflow**: Supports various project types and timelines

## Features

### Core Functionality

- ✅ **Deliverable Creation**: Clients can create detailed work requests
- ✅ **Contractor Assignment**: Direct assignment to specific contractors
- ✅ **Status Tracking**: Six-stage workflow management
- ✅ **Escrow System**: Secure payment holding and release
- ✅ **Submission Management**: Hash-based work submission with notes
- ✅ **User Analytics**: Track deliverables per user
- ✅ **Deadline Management**: Built-in deadline validation

### Status Workflow

```
CREATED → ASSIGNED → IN_PROGRESS → COMPLETED → APPROVED/REJECTED
```

1. **CREATED** (0): Initial deliverable creation
2. **ASSIGNED** (1): Contractor assigned by client
3. **IN_PROGRESS** (2): Work started by contractor
4. **COMPLETED** (3): Work submitted by contractor
5. **APPROVED** (4): Work approved, payment released
6. **REJECTED** (5): Work rejected, requires revision

## Contract Architecture

### Data Structures

#### Deliverable Record
```clarity
{
  title: (string-ascii 100),           // Project title
  description: (string-ascii 500),     // Detailed description
  client: principal,                   // Client's address
  contractor: (optional principal),    // Contractor's address
  payment-amount: uint,                // Payment in microSTX
  deadline: uint,                      // Block height deadline
  status: uint,                        // Current status (0-5)
  created-at: uint,                    // Creation block height
  completed-at: (optional uint)        // Completion block height
}
```

#### Submission Record
```clarity
{
  submission-hash: (string-ascii 64),  // Work submission hash
  submitted-at: uint,                  // Submission block height
  notes: (string-ascii 300)           // Contractor notes
}
```

### Maps
- `deliverables`: Main deliverable storage (uint → deliverable)
- `deliverable-submissions`: Submission data (uint → submission)
- `user-deliverables`: User's deliverable list (principal → list of uint)

## Installation & Deployment

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX for deployment
- Basic understanding of Clarity and Stacks blockchain

### Local Development

1. **Clone and Setup**
```bash
git clone <repository-url>
cd deliverable-contract
clarinet new deliverable-project
```

2. **Add Contract**
```bash
# Copy the contract to contracts/deliverable.clar
clarinet check
```

3. **Run Tests**
```bash
clarinet test
```

### Deployment

#### Testnet Deployment
```bash
clarinet deploy --testnet
```

#### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Usage Guide

### For Clients

#### 1. Create a Deliverable
```clarity
(contract-call? .deliverable create-deliverable
  "Website Development"
  "Build a responsive e-commerce website with payment integration"
  u1000000  ;; 1 STX in microSTX
  u1050     ;; Deadline block height
)
```

#### 2. Assign to Contractor
```clarity
(contract-call? .deliverable assign-deliverable
  u1  ;; deliverable-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; contractor address
)
```

#### 3. Deposit Payment (Escrow)
```clarity
(contract-call? .deliverable deposit-payment u1)
```

#### 4. Approve Completed Work
```clarity
(contract-call? .deliverable approve-deliverable u1)
```

### For Contractors

#### 1. Start Work
```clarity
(contract-call? .deliverable start-work u1)
```

#### 2. Submit Completed Work
```clarity
(contract-call? .deliverable submit-deliverable
  u1  ;; deliverable-id
  "a1b2c3d4e5f6..."  ;; IPFS hash or work identifier
  "Website completed with all requested features"
)
```

### Query Functions

#### Get Deliverable Details
```clarity
(contract-call? .deliverable get-deliverable u1)
```

#### Get User's Deliverables
```clarity
(contract-call? .deliverable get-user-deliverables tx-sender)
```

#### Check Status
```clarity
(contract-call? .deliverable get-status-name u4)  ;; Returns "APPROVED"
```

## API Reference

### Public Functions

#### `create-deliverable`
Creates a new deliverable with specified parameters.

**Parameters:**
- `title` (string-ascii 100): Project title
- `description` (string-ascii 500): Detailed description
- `payment-amount` (uint): Payment in microSTX
- `deadline` (uint): Deadline as block height

**Returns:** `(response uint uint)` - Deliverable ID on success

**Example:**
```clarity
(create-deliverable "Logo Design" "Create modern logo for tech startup" u500000 u1100)
```

#### `assign-deliverable`
Assigns a deliverable to a specific contractor.

**Parameters:**
- `deliverable-id` (uint): ID of the deliverable
- `contractor` (principal): Contractor's address

**Authorization:** Client only

#### `start-work`
Contractor indicates work has begun.

**Parameters:**
- `deliverable-id` (uint): ID of the deliverable

**Authorization:** Assigned contractor only

#### `submit-deliverable`
Submit completed work for review.

**Parameters:**
- `deliverable-id` (uint): ID of the deliverable
- `submission-hash` (string-ascii 64): Work identifier/hash
- `notes` (string-ascii 300): Submission notes

**Authorization:** Assigned contractor only

#### `approve-deliverable`
Approve work and release payment.

**Parameters:**
- `deliverable-id` (uint): ID of the deliverable

**Authorization:** Client only
**Side Effect:** Transfers payment to contractor

#### `reject-deliverable`
Reject submitted work.

**Parameters:**
- `deliverable-id` (uint): ID of the deliverable
- `reason` (string-ascii 200): Rejection reason

**Authorization:** Client only

### Read-Only Functions

#### `get-deliverable`
Retrieve complete deliverable information.

#### `get-deliverable-submission`
Get submission details for a deliverable.

#### `get-user-deliverables`
List all deliverable IDs associated with a user.

#### `get-deliverable-count`
Get total number of deliverables created.

#### `get-status-name`
Convert status number to readable string.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR_UNAUTHORIZED` | Caller not authorized for this action |
| 101 | `ERR_NOT_FOUND` | Deliverable does not exist |
| 102 | `ERR_INVALID_STATUS` | Invalid status transition |
| 103 | `ERR_INSUFFICIENT_PAYMENT` | Payment amount too low |
| 104 | `ERR_ALREADY_EXISTS` | Resource already exists |
| 105 | `ERR_INVALID_DEADLINE` | Deadline must be in the future |

## Security Considerations

### Authorization Model
- **Client Controls**: Creation, assignment, approval, rejection, payment deposit
- **Contractor Controls**: Starting work, submitting deliverables
- **Status-Based Access**: Functions only work with appropriate status

### Payment Security
- Escrow system prevents payment loss
- Automatic transfer on approval
- Client deposits payment before work begins
- Payments stored in contract address until release

### Best Practices

1. **Always Deposit Payment**: Use `deposit-payment` after assignment
2. **Verify Contractor**: Double-check contractor address before assignment
3. **Set Realistic Deadlines**: Allow sufficient time for quality work
4. **Clear Descriptions**: Provide detailed requirements to avoid disputes
5. **Document Submissions**: Use IPFS hashes for work submissions

## Testing

### Unit Tests

Create comprehensive tests covering:
- Deliverable lifecycle management
- Authorization controls
- Payment flows
- Error conditions
- Edge cases

### Test Example
```clarity
;; Test deliverable creation
(define-test create-deliverable-test
  (let ((result (contract-call? .deliverable create-deliverable
                  "Test Project"
                  "Test description"
                  u1000000
                  u2000)))
    (asserts! (is-ok result) "Should create deliverable successfully")
    (asserts! (is-eq (unwrap! result) u1) "Should return deliverable ID 1")
  )
)
```

### Integration Testing
- Test with real STX transfers
- Verify gas costs
- Test deadline enforcement
- Multi-user scenarios

## Contributing

### Development Setup
1. Fork the repository
2. Create feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit pull request

### Code Standards
- Follow Clarity best practices
- Include comprehensive error handling
- Add inline documentation
- Maintain gas efficiency

### Reporting Issues
- Use GitHub issues
- Include reproduction steps
- Specify Stacks network (testnet/mainnet)
- Include relevant transaction IDs

## Roadmap

### Planned Features
- [ ] Multi-milestone deliverables
- [ ] Dispute resolution system
- [ ] Reputation scoring
- [ ] Template deliverables
- [ ] Bulk operations
- [ ] Integration with popular development tools

### Community Requests
- [ ] Mobile app integration
- [ ] Enhanced analytics
- [ ] Multi-token support
- [ ] Automated testing framework