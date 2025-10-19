# UtilityDeposit

A multi-signature wallet smart contract for managing utility security deposits on the Stacks blockchain, requiring approval from both the customer and utility company before withdrawals.

## Overview

UtilityDeposit is a Clarity smart contract that provides a secure and transparent way to manage security deposits for utility services. The contract implements a multi-signature withdrawal mechanism where both the customer and utility company must approve before funds can be released, ensuring fair and mutual agreement on deposit returns.

## Features

- **Multi-Signature Security**: Requires approval from both customer and utility company before any withdrawal
- **Transparent Deposit Management**: All deposit records are stored on-chain with complete transparency
- **Flexible Approval System**: Both parties can approve or revoke their approval before withdrawal
- **Atomic Withdrawals**: Funds are only released when both parties have approved
- **Immutable Audit Trail**: All transactions and approvals are permanently recorded on the blockchain
- **Access Control**: Strict authorization checks ensure only designated parties can perform specific actions
- **Deposit Tracking**: Unique deposit IDs with comprehensive metadata including amounts, timestamps, and status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Version**: 1.0.0
- **Contract**: UtilityDeposit.clar

### Data Structures

**Deposits Map**
```clarity
{
  deposit-id: uint,
  customer: principal,
  utility: principal,
  amount: uint,
  customer-approved: bool,
  utility-approved: bool,
  withdrawn: bool,
  created-at: uint
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-DEPOSIT-NOT-FOUND | Deposit ID does not exist |
| u102 | ERR-DEPOSIT-ALREADY-EXISTS | Deposit already exists |
| u103 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u104 | ERR-ALREADY-APPROVED | Party has already approved this withdrawal |
| u105 | ERR-NOT-APPROVED | Party has not approved the withdrawal |
| u106 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u107 | ERR-DEPOSIT-ALREADY-WITHDRAWN | Deposit has already been withdrawn |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Version 2.0 or higher
- [Node.js](https://nodejs.org/) - Version 14 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UtilityDeposit
```

2. Navigate to the contract directory:
```bash
cd UtilityDeposit_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

## Usage Examples

### Creating a Deposit

A customer creates a new deposit by specifying the utility company and deposit amount:

```clarity
;; Customer creates a deposit of 1000 STX for a utility company
(contract-call? .UtilityDeposit create-deposit 'SP2UTILITY... u1000000000)
;; Returns: (ok u1) - The deposit ID
```

### Approving Withdrawals

Both parties must approve before funds can be withdrawn:

```clarity
;; Customer approves withdrawal for deposit ID 1
(contract-call? .UtilityDeposit customer-approve-withdrawal u1)
;; Returns: (ok true)

;; Utility company approves withdrawal for deposit ID 1
(contract-call? .UtilityDeposit utility-approve-withdrawal u1)
;; Returns: (ok true)
```

### Revoking Approval

Either party can revoke their approval before withdrawal:

```clarity
;; Customer revokes their approval
(contract-call? .UtilityDeposit customer-revoke-approval u1)
;; Returns: (ok true)

;; Utility revokes their approval
(contract-call? .UtilityDeposit utility-revoke-approval u1)
;; Returns: (ok true)
```

### Withdrawing Funds

Once both parties have approved, either can execute the withdrawal:

```clarity
;; Either customer or utility can withdraw after both approvals
(contract-call? .UtilityDeposit withdraw-deposit u1)
;; Returns: (ok true)
;; Funds are transferred back to the customer
```

### Querying Deposit Information

```clarity
;; Get deposit details
(contract-call? .UtilityDeposit get-deposit u1)
;; Returns deposit data or none

;; Check if deposit exists
(contract-call? .UtilityDeposit deposit-exists u1)
;; Returns: true or false

;; Check if fully approved
(contract-call? .UtilityDeposit is-fully-approved u1)
;; Returns: (ok true) or (ok false)

;; Get current deposit counter
(contract-call? .UtilityDeposit get-deposit-counter)
;; Returns: (ok u5) - Current counter value
```

## Contract Functions Documentation

### Public Functions

#### create-deposit
```clarity
(define-public (create-deposit (utility principal) (amount uint)))
```
Creates a new deposit record and transfers STX to the contract.

**Parameters:**
- `utility`: Principal address of the utility company
- `amount`: Deposit amount in micro-STX

**Returns:** `(ok uint)` - The new deposit ID

**Validations:**
- Amount must be greater than zero
- Utility address must be different from customer
- Customer must have sufficient STX balance

---

#### customer-approve-withdrawal
```clarity
(define-public (customer-approve-withdrawal (deposit-id uint)))
```
Allows the customer to approve withdrawal of their deposit.

**Parameters:**
- `deposit-id`: ID of the deposit to approve

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the customer
- Deposit must exist
- Deposit must not be withdrawn
- Customer must not have already approved

---

#### utility-approve-withdrawal
```clarity
(define-public (utility-approve-withdrawal (deposit-id uint)))
```
Allows the utility company to approve withdrawal of the deposit.

**Parameters:**
- `deposit-id`: ID of the deposit to approve

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the utility
- Deposit must exist
- Deposit must not be withdrawn
- Utility must not have already approved

---

#### customer-revoke-approval
```clarity
(define-public (customer-revoke-approval (deposit-id uint)))
```
Allows the customer to revoke their withdrawal approval.

**Parameters:**
- `deposit-id`: ID of the deposit

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the customer
- Deposit must exist
- Deposit must not be withdrawn
- Customer must have previously approved

---

#### utility-revoke-approval
```clarity
(define-public (utility-revoke-approval (deposit-id uint)))
```
Allows the utility to revoke their withdrawal approval.

**Parameters:**
- `deposit-id`: ID of the deposit

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the utility
- Deposit must exist
- Deposit must not be withdrawn
- Utility must have previously approved

---

#### withdraw-deposit
```clarity
(define-public (withdraw-deposit (deposit-id uint)))
```
Withdraws the deposit and transfers funds back to the customer. Requires both parties to have approved.

**Parameters:**
- `deposit-id`: ID of the deposit to withdraw

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be either customer or utility
- Deposit must exist
- Deposit must not be already withdrawn
- Both customer and utility must have approved

---

### Read-Only Functions

#### get-deposit
```clarity
(define-read-only (get-deposit (deposit-id uint)))
```
Retrieves complete deposit information.

**Parameters:**
- `deposit-id`: ID of the deposit

**Returns:** `(some {...})` with deposit data or `none`

---

#### deposit-exists
```clarity
(define-read-only (deposit-exists (deposit-id uint)))
```
Checks if a deposit exists.

**Parameters:**
- `deposit-id`: ID of the deposit

**Returns:** `true` or `false`

---

#### get-deposit-counter
```clarity
(define-read-only (get-deposit-counter))
```
Returns the current deposit counter value.

**Returns:** `(ok uint)` - Current counter value

---

#### is-fully-approved
```clarity
(define-read-only (is-fully-approved (deposit-id uint)))
```
Checks if both parties have approved the withdrawal.

**Parameters:**
- `deposit-id`: ID of the deposit

**Returns:** `(ok true)` if both approved, `(ok false)` otherwise

## Deployment Guide

### Local Development with Clarinet

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and test the contract:
```clarity
;; The contract is automatically loaded in the console
;; Test creating a deposit
(contract-call? .UtilityDeposit create-deposit 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u1000000000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the deployment plan carefully

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

**Important:** Always test thoroughly on testnet before deploying to mainnet.

## Testing

Run the test suite using Clarinet:

```bash
clarinet test
```

Run specific tests:
```bash
clarinet test tests/UtilityDeposit_test.ts
```

## Security Notes

### Best Practices

1. **Amount Verification**: Always verify the deposit amount before creating a deposit
2. **Address Verification**: Ensure the utility address is correct before creating a deposit
3. **Approval Management**: Be cautious when approving withdrawals; verify all conditions are met
4. **Revocation Window**: Use the revoke functionality if you need to cancel an approval before withdrawal
5. **Transaction Monitoring**: Monitor all transactions and approvals on the blockchain

### Security Features

- **Multi-Signature Protection**: Prevents unilateral withdrawal by either party
- **Access Control**: Role-based permissions ensure only authorized parties can perform actions
- **Immutability**: Once withdrawn, deposits cannot be modified or re-withdrawn
- **Transparent State**: All deposit states are publicly verifiable on-chain
- **Atomic Operations**: All state changes are atomic, preventing partial state updates

### Known Limitations

- Once a deposit is created, the amount cannot be modified
- The customer and utility addresses cannot be changed after deposit creation
- Withdrawn deposits remain in the map with the `withdrawn` flag set to `true`
- No built-in dispute resolution mechanism; requires off-chain coordination

### Audit Status

This contract has not undergone a formal security audit. Users should:
- Conduct their own security review
- Test thoroughly on testnet before mainnet deployment
- Consider a professional security audit for production use
- Start with small amounts when first using the contract

## Use Cases

- **Utility Deposits**: Security deposits for electricity, water, gas services
- **Rental Deposits**: Property rental security deposits with landlord-tenant approval
- **Service Agreements**: Deposits for any service requiring mutual approval for release
- **Escrow Services**: Basic escrow functionality with two-party approval
- **Subscription Services**: Refundable deposits for subscription-based utilities

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and commercial use. Please review and modify according to your specific needs and legal requirements.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature deposit creation
- Approval and revocation system
- Withdrawal functionality
- Read-only query functions
- Complete error handling

## Additional Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Stacks Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
