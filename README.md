# Decentralized Public Fisheries and Marine Resource Management System

A comprehensive blockchain-based system for managing marine resources, fishing operations, and conservation efforts using Clarity smart contracts on the Stacks blockchain.

## System Overview

This system consists of five interconnected smart contracts that work together to ensure sustainable fishing practices, marine conservation, and regulatory compliance:

### 1. Commercial Fishing License Management (`fishing-licenses.clar`)
- Issues and manages fishing permits
- Tracks quota allocations per license
- Handles license renewals and suspensions
- Manages different license types (commercial, recreational, charter)

### 2. Fish Stock Monitoring and Conservation (`fish-stocks.clar`)
- Monitors fish population data
- Implements sustainable fishing quotas
- Tracks catch reports and compliance
- Manages seasonal fishing restrictions

### 3. Seafood Safety and Quality Inspection (`seafood-safety.clar`)
- Registers and monitors processing facilities
- Conducts safety inspections
- Issues safety certifications
- Tracks food safety violations

### 4. Marine Protected Area Management (`marine-protected-areas.clar`)
- Defines and manages protected marine zones
- Monitors conservation activities
- Tracks ecosystem health metrics
- Manages access permissions for research

### 5. Fishing Vessel Safety and Compliance (`vessel-safety.clar`)
- Registers fishing vessels
- Conducts safety inspections
- Issues safety certificates
- Monitors compliance with maritime regulations

## Key Features

- **Decentralized Governance**: Community-driven decision making for fishing quotas and regulations
- **Transparent Tracking**: All licenses, inspections, and compliance data stored on-chain
- **Automated Compliance**: Smart contract enforcement of fishing quotas and safety requirements
- **Conservation Focus**: Built-in mechanisms to protect marine ecosystems
- **Multi-stakeholder Support**: Designed for fishermen, regulators, conservationists, and consumers

## Contract Architecture

Each contract operates independently while maintaining data consistency across the system:

- **Data Integrity**: All contracts use consistent data structures and validation
- **Access Control**: Role-based permissions for different user types
- **Audit Trail**: Complete transaction history for all operations
- **Emergency Controls**: Admin functions for critical situations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation
\`\`\`bash
git clone <repository-url>
cd fisheries-management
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

### Issue a Fishing License
\`\`\`clarity
(contract-call? .fishing-licenses issue-license
'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX17ECNWWALK
"commercial"
u1000
u365)
\`\`\`

### Report Fish Catch
\`\`\`clarity
(contract-call? .fish-stocks report-catch
u1
"salmon"
u50
u1234567890)
\`\`\`

### Register Processing Facility
\`\`\`clarity
(contract-call? .seafood-safety register-facility
"Ocean Fresh Processing"
"123 Harbor St, Fishtown"
"processing")
\`\`\`

## Governance

The system includes governance mechanisms for:
- Setting fishing quotas
- Updating safety standards
- Modifying protected area boundaries
- Adjusting license fees and requirements

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please open an issue in the GitHub repository.
