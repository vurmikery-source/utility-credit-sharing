## Overview

The Utility Credit Sharing Platform provides a trustless mechanism for managing and transferring prepaid utility credits between community members. Credits are recorded immutably on the blockchain, ensuring transparency and preventing fraud.

## Key Features

### Credit Management
- **Register Credits**: Households can register their prepaid utility credits (electricity or water)
- **Track Balances**: Real-time balance tracking for each household
- **Credit Types**: Support for different utility types with separate accounting

### Peer-to-Peer Transfers
- **Direct Transfers**: Send credits directly to neighbors' accounts
- **Transfer History**: Complete audit trail of all transactions
- **Credit Verification**: Automated validation of sufficient balances

### Community Marketplace
- **List Credits**: Offer surplus credits for sharing with pricing
- **Browse Listings**: View available credits from neighbors
- **Accept Offers**: Purchase credits from listed offers

### Request System
- **Credit Requests**: Request specific amounts from other households
- **Approval Workflow**: Credit owners approve or deny requests
- **Request Tracking**: Monitor pending and completed requests

### Administrative Features
- **Account Management**: Register and manage household accounts
- **Credit Deduction**: Use credits for actual utility consumption
- **Balance Inquiries**: Query current balances and transaction history

## Technical Implementation

### Data Structures
- **Households**: Account information with accumulated credits by type
- **Listings**: Available credits for sharing with pricing
- **Requests**: Pending credit transfer requests
- **Transfer Records**: Complete transaction history

### Security Features
- Principal-based authentication
- Balance validation before transfers
- Atomic operations to prevent double-spending
- Immutable transaction records

## Usage Scenarios

### Scenario 1: Surplus Sharing
A household with excess prepaid electricity credits lists them on the platform. A neighbor purchases the credits at an agreed rate, helping both parties optimize their utility usage.

### Scenario 2: Emergency Assistance
A household runs low on water credits before their next payment cycle. They request credits from a neighbor who approves the transfer, ensuring continuous service.

### Scenario 3: Community Pooling
Multiple households maintain credit reserves and share among themselves, creating a mutual aid network that benefits the entire community.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- Community agreement on credit valuation

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Functions

### Public Functions
- `register-household`: Initialize a household account
- `add-credits`: Register new prepaid credits
- `transfer-credits`: Send credits to another household
- `list-credits`: Offer credits in the marketplace
- `remove-listing`: Cancel a credit listing
- `accept-listing`: Purchase listed credits
- `request-credits`: Request credits from another household
- `approve-request`: Grant a credit request
- `deny-request`: Decline a credit request
- `deduct-credits`: Record actual utility consumption

### Read-Only Functions
- `get-household-balance`: Check household credit balance
- `get-household-info`: Retrieve household details
- `get-listing`: View specific listing details
- `get-request`: Check request status
- `get-transfer-history`: Query transaction records

## Security Considerations

- Only registered households can participate
- Credit transfers require sufficient balances
- All operations are authenticated via blockchain principals
- Transaction history provides complete audit trail
- No central authority required for operation

## Future Enhancements

- Multi-signature approvals for large transfers
- Time-locked credit reserves
- Automated price discovery mechanisms
- Integration with smart meters
- Credit expiration management
- Community governance features

## License

MIT License - See LICENSE file for details

## Support

For questions or issues, consult the documentation in the `/docs` directory or review the contract source code.
