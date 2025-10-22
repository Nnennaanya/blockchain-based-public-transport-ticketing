# Blockchain-Based Public Transport Ticketing

## Overview

A blockchain-powered ticketing system for buses, trains, and subways designed to prevent fraud and ensure transparent payments. This decentralized platform leverages the Stacks blockchain and Clarity smart contracts to modernize public transportation ticketing with immutable records and cryptographic verification.

## Features

- **Digital Ticket Issuance**: Issue and manage tamper-proof digital tickets on-chain
- **Fare Verification**: Real-time verification of fare payments and ticket authenticity
- **Fraud Prevention**: Blockchain-based validation prevents ticket duplication and fraud
- **Transparent Payments**: Complete audit trail of all ticket purchases and fare transactions
- **Multi-Modal Support**: Works across different transport types (buses, trains, subways)
- **Secure Validation**: Cryptographic proof of ticket ownership and validity

## Smart Contracts

### ticket-registry
Manages the digital ticketing infrastructure on-chain:
- Ticket issuance with unique identifiers
- Ticket type management (single, daily, weekly, monthly passes)
- Validity period tracking
- Ticket status management (active, used, expired)
- Route and zone-based ticketing support

### fare-verifier
Handles fare payment verification and ticket authentication:
- Fare payment validation
- Ticket authenticity verification
- Usage tracking and redemption
- Fare calculation based on zones/routes
- Payment history and receipts

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing framework

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity and blockchain concepts

### Installation

```bash
# Clone the repository
git clone https://github.com/Nnennaanya/blockchain-based-public-transport-ticketing.git

# Navigate to project directory
cd blockchain-based-public-transport-ticketing

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Purchasing Tickets

Users can purchase digital tickets through the `ticket-registry` contract. Each ticket is issued with a unique on-chain identifier and validity period.

### Validating Tickets

Ticket validators use the `fare-verifier` contract to authenticate tickets in real-time. The contract verifies ticket validity, fare payment, and usage status.

### Checking Ticket Status

Both passengers and validators can query the blockchain to verify ticket status, validity period, and usage history.

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

### Local Development

```bash
clarinet console
```

## Project Structure

```
blockchain-based-public-transport-ticketing/
├── contracts/
│   ├── ticket-registry.clar
│   └── fare-verifier.clar
├── tests/
├── settings/
├── Clarinet.toml
└── README.md
```

## Key Benefits

- **Eliminates Paper Tickets**: Fully digital, environmentally friendly solution
- **Reduces Fraud**: Blockchain validation prevents counterfeit tickets
- **Transparent Operations**: All transactions recorded on immutable ledger
- **Real-Time Verification**: Instant validation at entry points
- **Cost Efficient**: Reduces operational costs of physical ticket management
- **User Friendly**: Simple purchase and validation process

## Security Considerations

- All ticket purchases are cryptographically verified
- Ticket ownership is tied to user principals
- Time-based expiry prevents ticket reuse
- Smart contracts enforce fare rules at protocol level
- Immutable records provide complete audit trails

## Use Cases

- **Urban Bus Systems**: Single ride and day pass tickets
- **Metro/Subway Networks**: Zone-based fare calculation
- **Regional Rail**: Multi-stop journey tickets
- **Integrated Transit**: Cross-modal ticket validity

## License

MIT

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Contact

For questions and support, please open an issue in the GitHub repository.
