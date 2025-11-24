# Digital Heritage Registry

A blockchain-based registry for preserving and managing cultural artifacts, artworks, and historical documents with immutable proof-of-origin and ownership tracking.

## Overview

The Digital Heritage Registry provides a decentralized platform for cultural institutions, museums, collectors, and historians to register and track heritage items on the Stacks blockchain. Each artifact receives a unique digital identity with verifiable provenance and ownership history.

## Features

- **Artifact Registration**: Register cultural artifacts with comprehensive metadata including title, creator, origin date, and detailed descriptions
- **Proof of Origin**: Immutable verification of artifact authenticity and historical provenance
- **Ownership Tracking**: Complete ownership transfer history with timestamped records
- **Custodial Permissions**: Flexible permission system for institutions managing artifacts on behalf of owners
- **Authentication Records**: Maintain expert authentication and appraisal records
- **Public Registry**: Transparent, queryable registry of heritage items accessible to researchers and the public

## Smart Contracts

### heritage-core.clar

The main contract handling:
- Artifact metadata storage and management
- Ownership transfers and custody arrangements
- Authentication proof systems
- Artifact status management (active, archived, disputed)
- Custodial permission controls

## Use Cases

- **Museums & Cultural Institutions**: Register collections and manage custodial relationships
- **Private Collectors**: Prove ownership and maintain provenance records
- **Art Galleries**: Verify authenticity and track exhibition history
- **Historians & Researchers**: Access verified heritage artifact data
- **Heritage Preservation Organizations**: Document and preserve cultural heritage digitally

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites

- Clarinet 2.0+
- Node.js 18+
- npm or yarn

### Installation

```bash
# Install dependencies
npm install

# Run tests
npm test

# Check contracts
clarinet check
```

## Project Structure

```
digital-heritage-registry/
├── contracts/
│   └── heritage-core.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── package.json
```

## Security Considerations

- Artifact metadata is immutable once registered
- Only current owners can transfer ownership
- Custodial permissions require explicit authorization
- All operations are recorded with block height timestamps
- Contract includes safety checks for data integrity

## Contributing

This project is part of the Stacks ecosystem. Contributions are welcome following standard blockchain development practices.

## License

MIT License - see LICENSE file for details

## Contact

For questions about heritage preservation or implementation details, please open an issue in this repository.
