# Decentralized Public Lost and Found Services Management

A comprehensive blockchain-based system for managing lost and found items in public transportation and government buildings, built on the Stacks blockchain using Clarity smart contracts.

## System Overview

This system consists of five interconnected smart contracts that manage the entire lifecycle of lost and found items:

### Core Contracts

1. **Lost Property Tracking Contract** (`lost-property-tracking.clar`)
    - Registers and tracks lost items
    - Manages item metadata and location information
    - Handles status updates throughout the item lifecycle

2. **Property Return Coordination Contract** (`property-return-coordination.clar`)
    - Facilitates the return process between finders and owners
    - Manages verification and claim processes
    - Handles return confirmations and disputes

3. **Unclaimed Property Auction Contract** (`unclaimed-property-auction.clar`)
    - Manages auctions for items unclaimed after specified periods
    - Handles bidding processes and auction settlements
    - Distributes proceeds according to predefined rules

4. **Evidence Storage Management Contract** (`evidence-storage-management.clar`)
    - Tracks items that may serve as evidence in criminal cases
    - Manages chain of custody for legal compliance
    - Handles evidence release and retention policies

5. **Public Notification Contract** (`public-notification.clar`)
    - Coordinates advertising of found items
    - Manages auction notices and public announcements
    - Handles notification preferences and delivery

## Key Features

- **Decentralized Management**: No single point of failure
- **Transparent Process**: All actions recorded on blockchain
- **Automated Workflows**: Smart contract automation reduces manual overhead
- **Legal Compliance**: Built-in evidence handling and chain of custody
- **Public Transparency**: Open notification system for found items
- **Fair Auctions**: Transparent bidding process for unclaimed items

## Data Structures

### Item Status Flow
\`\`\`
REPORTED → FOUND → CLAIMED → RETURNED
↓         ↓        ↓
UNCLAIMED → AUCTION → SOLD
↓
EVIDENCE → RELEASED/RETAINED
\`\`\`

### Core Data Types

- **Item Records**: Comprehensive metadata including description, location, timestamps
- **User Profiles**: Verified identities for claimants and finders
- **Auction Records**: Bidding history and settlement details
- **Evidence Chain**: Legal custody tracking and documentation
- **Notifications**: Public announcements and targeted communications

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for interaction

### Installation
\`\`\`bash
git clone <repository-url>
cd lost-found-system
npm install
clarinet check
\`\`\`

### Testing
\`\`\`bash
npm test
\`\`\`

### Deployment
\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Usage Examples

### Reporting a Lost Item
\`\`\`clarity
(contract-call? .lost-property-tracking report-lost-item
"iPhone 13 Pro"
"Black iPhone with cracked screen"
"Central Station Platform 2"
u1640995200)
\`\`\`

### Registering a Found Item
\`\`\`clarity
(contract-call? .lost-property-tracking register-found-item
"iPhone 13 Pro"
"Black iPhone found on platform"
"Central Station Platform 2"
u1640995200)
\`\`\`

### Claiming an Item
\`\`\`clarity
(contract-call? .property-return-coordination initiate-claim
u1
"Serial number: ABC123, Personal photos as proof")
\`\`\`

## Security Considerations

- All contracts implement proper access controls
- Evidence handling follows legal chain of custody requirements
- Auction processes include anti-manipulation measures
- User verification prevents fraudulent claims

## Contributing

Please read the PR-DETAILS.md file for contribution guidelines and development workflow.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
