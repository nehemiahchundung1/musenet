A blockchain-based museum ticketing system built on Stacks using Clarity smart contracts. MuseNet provides verified digital passes that prevent fraud and enable secure, transparent ticket management for museums and cultural institutions.

## Overview

MuseNet transforms traditional museum ticketing by creating tokenized digital passes on the Stacks blockchain. Each ticket is a unique digital asset that can be verified, transferred, and tracked throughout its lifecycle, eliminating counterfeit tickets and providing museums with better analytics and control.

## Core Features

### 🎫 Ticket Management
- **Mint New Tickets**: Museums can create new tickets for specific exhibitions or events
- **Ticket Validation**: Verify ticket authenticity and validity at entry points
- **Transfer Tickets**: Users can transfer tickets to other visitors
- **Exhibition Tracking**: Each ticket is tied to a specific exhibition with capacity limits

### 🏛️ Museum Administration
- **Exhibition Creation**: Museums can create new exhibitions with custom parameters
- **Capacity Management**: Set maximum visitor limits for each exhibition
- **Revenue Tracking**: Monitor ticket sales and revenue generation
- **Access Control**: Only authorized museum staff can create exhibitions

### 🔒 Security Features
- **Fraud Prevention**: Blockchain-based verification prevents counterfeit tickets
- **Ownership Tracking**: Clear chain of ownership for each ticket
- **Immutable Records**: All transactions are permanently recorded on-chain
- **Role-Based Access**: Different permission levels for museums vs. visitors

## Smart Contract Architecture

### Data Structures

#### Tickets
- `ticket-id`: Unique identifier for each ticket
- `owner`: Current ticket holder's principal
- `exhibition-id`: Associated exhibition
- `mint-block`: Block height when ticket was created
- `used`: Boolean indicating if ticket has been redeemed

#### Exhibitions
- `exhibition-id`: Unique exhibition identifier
- `name`: Exhibition title
- `museum`: Museum principal that owns the exhibition
- `max-capacity`: Maximum number of tickets available
- `current-sales`: Number of tickets sold
- `price`: Ticket price in microSTX
- `start-block`: When exhibition opens
- `end-block`: When exhibition closes
- `active`: Whether exhibition is currently accepting visitors

## Usage

### For Museums

1. **Register as Museum**: Museums must be registered in the system
2. **Create Exhibition**: Set up new exhibitions with pricing and capacity
3. **Monitor Sales**: Track ticket sales and visitor analytics
4. **Validate Entries**: Verify tickets at museum entrances

### For Visitors

1. **Purchase Tickets**: Buy tickets for available exhibitions
2. **Transfer Tickets**: Send tickets to friends or family
3. **Redeem at Entry**: Present ticket for validation at museum
4. **View Ticket History**: Check owned and used tickets

## Installation & Setup

```bash
# Clone the repository
git clone <repository-url>
cd musenet

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet (when ready)
clarinet deploy --testnet
```

## Contract Functions

### Public Functions

- `create-exhibition`: Create new museum exhibition
- `mint-ticket`: Purchase a ticket for an exhibition  
- `transfer-ticket`: Transfer ticket ownership
- `use-ticket`: Redeem ticket at museum entry
- `register-museum`: Register as an authorized museum

### Read-Only Functions

- `get-ticket`: Retrieve ticket information
- `get-exhibition`: Get exhibition details
- `get-tickets-by-owner`: List user's tickets
- `get-exhibition-sales`: Check exhibition capacity and sales
- `is-ticket-valid`: Verify ticket validity

## Error Codes

- `u100`: Ticket not found
- `u101`: Exhibition not found  
- `u102`: Not ticket owner
- `u103`: Ticket already used
- `u104`: Exhibition at capacity
- `u105`: Exhibition not active
- `u106`: Insufficient payment
- `u107`: Not authorized museum
- `u108`: Invalid exhibition parameters

## Security Considerations

- All ticket operations require proper ownership verification
- Museums must be pre-registered to create exhibitions
- Ticket usage is irreversible once redeemed
- Exhibition parameters cannot be modified after creation
- All financial transactions are handled securely through native STX

## Development Status

This project is in active development. Current features include:
- ✅ Basic ticket minting and ownership
- ✅ Exhibition management system
- ✅ Ticket transfer functionality
- ✅ Entry validation system
- ✅ Museum registration and authorization

## Contributing

Contributions are welcome! Please ensure all tests pass and code follows Clarity best practices.

## License

This project is open source and available under the MIT License.