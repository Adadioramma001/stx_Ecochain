#  EcoChain - Decentralized Carbon Credit Marketplace

EcoChain is a revolutionary decentralized carbon credit marketplace built on the Stacks blockchain, enabling transparent, verifiable, and efficient trading of carbon credits while promoting environmental sustainability.

##  Overview

EcoChain addresses the critical need for transparent carbon credit trading by providing:

- **Transparent Verification**: Decentralized validator network ensures project authenticity
- **NFT Carbon Credits**: Each credit is a unique, traceable NFT with complete provenance
- **Corporate Accountability**: Built-in commitment tracking for corporate carbon neutrality goals
- **Validator Rewards**: Stake ECO tokens to become a validator and earn rewards
- **Impact Multipliers**: Bonus credits for high-impact environmental projects

##  Features

###  Project Management
- **Project Registration**: Environmental project owners can register carbon offset projects
- **Decentralized Validation**: Staked validators verify project legitimacy
- **Impact Scoring**: Projects receive verification scores based on validator consensus
- **Time-locked Releases**: Credits are released based on project milestones

###  Carbon Credit Trading
- **NFT Credits**: Each carbon credit is a unique NFT representing CO2 tons offset
- **Vintage Tracking**: Credits include vintage year for accurate accounting
- **Permanent Retirement**: Credits can be permanently retired for carbon neutrality claims
- **Transfer System**: Seamless credit transfers between parties

###  Corporate Features
- **Commitment Tracking**: Set and track annual carbon neutrality targets
- **Purchase History**: Complete audit trail of credit purchases and retirements
- **Offset Percentage**: Automatic calculation of carbon footprint offset percentage
- **Compliance Reporting**: Built-in tools for sustainability reporting

###  Validator Network
- **Staked Validation**: Validators stake ECO tokens to participate in project verification
- **Reputation System**: Validators build reputation through accurate project assessments
- **Reward Distribution**: Validators earn ECO tokens for quality verification work
- **Decentralized Governance**: Community-driven project approval process

##  Architecture

### Smart Contract Components

```
EcoChain Contract
├── Project Management
│   ├── Project Registration
│   ├── Validator Staking
│   └── Verification System
├── Carbon Credit System
│   ├── NFT Minting
│   ├── Credit Trading
│   └── Retirement Tracking
├── Corporate Tools
│   ├── Commitment Setting
│   ├── Purchase Tracking
│   └── Offset Calculation
└── Governance
    ├── ECO Token Distribution
    ├── Validator Rewards
    └── Admin Functions
```

### Data Structures

- **Projects**: Environmental offset projects with verification scores
- **Carbon Credits**: NFTs representing verified CO2 offset tons
- **Validators**: Staked participants who verify project legitimacy
- **Corporate Commitments**: Company carbon neutrality goals and progress

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)
- Node.js 16+ (for frontend development)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-org/ecochain.git
   cd ecochain
   ```

2. **Install dependencies**
   ```bash
   clarinet install
   ```

3. **Run tests**
   ```bash
   clarinet test
   ```

4. **Deploy to testnet**
   ```bash
   clarinet deploy --testnet
   ```

### Contract Deployment

1. **Initialize token supply**
   ```clarity
   (contract-call? .ecochain initialize-token-supply)
   ```

2. **Register your first project**
   ```clarity
   (contract-call? .ecochain register-project 
     "Solar Farm Kenya" 
     "1MW solar installation offsetting 2000 tons CO2/year"
     "Solar Energy"
     "Nairobi, Kenya"
     u2000000 ;; 2000 tons with 6 decimal precision
     u120)    ;; 1.2x impact multiplier
   ```

##  Usage Examples

### For Project Owners

```clarity
;; Register a reforestation project
(contract-call? .ecochain register-project
  "Amazon Reforestation"
  "Reforestation of 1000 hectares in Amazon rainforest"
  "Reforestation"
  "Brazil"
  u5000000000 ;; 5000 tons
  u150)       ;; 1.5x multiplier for high-impact project
```

### For Validators

```clarity
;; Become a validator by staking ECO tokens
(contract-call? .ecochain stake-as-validator u10000000) ;; 10 ECO tokens

;; Validate a project
(contract-call? .ecochain validate-project
  u1     ;; project-id
  u85    ;; validation score (85%)
  "Field verification completed. Excellent project with strong environmental impact.")
```

### For Corporations

```clarity
;; Set carbon neutrality commitment
(contract-call? .ecochain set-corporate-commitment
  u100000000 ;; 100 tons annual target
  u1000000)  ;; deadline block height

;; Purchase and retire credits
(contract-call? .ecochain purchase-for-commitment u1 u1000)
(contract-call? .ecochain retire-credit u1)
```

##  Token Economics

### ECO Token Utility
- **Validator Staking**: Minimum 1 ECO token required to become validator
- **Governance**: Vote on protocol parameters and upgrades
- **Rewards**: Validators earn ECO tokens for accurate project verification
- **Marketplace Fees**: Reduced trading fees for ECO token holders

### Carbon Credit NFTs
- **Unique Identification**: Each credit has unique ID and metadata
- **Vintage Tracking**: Year of CO2 offset clearly recorded
- **Impact Multipliers**: High-impact projects receive bonus credits
- **Permanent Retirement**: Credits are burned when retired

##  Security Features

- **Input Validation**: All user inputs are thoroughly validated
- **Access Control**: Role-based permissions for critical functions
- **Staking Requirements**: Validators must stake tokens to participate
- **Audit Trail**: Complete transaction history for all credits
- **Emergency Controls**: Admin functions for critical security situations

##  Testing

Run the comprehensive test suite:

```bash
# Unit tests
clarinet test

# Integration tests
clarinet test --integration

# Coverage report
clarinet test --coverage
```

### Test Coverage
-  Project registration and validation
-  Credit minting and transfers
-  Validator staking and unstaking
-  Corporate commitment tracking
-  Error handling and edge cases
-  Access control and permissions

##  Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Process
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

### Code Style
- Follow [Clarity best practices](https://docs.stacks.co/docs/write-smart-contracts/best-practices)
- Include comprehensive error handling
- Write clear, descriptive function names
- Add inline documentation for complex logic

##  Roadmap

### Phase 1: Core Infrastructure 
- [x] Smart contract development
- [x] Validator network implementation
- [x] Basic credit trading

### Phase 2: Enhanced Features 
- [ ] Web3 frontend application
- [ ] Mobile app for credit trading
- [ ] Advanced analytics dashboard
- [ ] API for external integrations

### Phase 3: Ecosystem Expansion 
- [ ] Cross-chain bridge support
- [ ] Institutional trading features
- [ ] Automated market makers
- [ ] Carbon futures contracts

### Phase 4: Global Scale 
- [ ] Regulatory compliance tools
- [ ] Enterprise partnerships
- [ ] Global project network
- [ ] Impact measurement tools

##  License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.



**Building a sustainable future, one carbon credit at a time** 🌱

*EcoChain is committed to transparency, environmental impact, and decentralized governance in the fight against climate change.*