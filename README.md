# MoodMint

Emotion AI protocol minting synthetic tokens tied to sentiment analytics, affective computing, and emotional data infrastructure growth.

## Overview

MoodMint is a decentralized protocol built on the Stacks blockchain that enables users to mint synthetic tokens based on emotional and sentiment data. The protocol creates a unique intersection between affective computing and blockchain technology, allowing participants to tokenize emotional states and build a comprehensive emotional data infrastructure.

The protocol features both fungible tokens (MOOD) for sentiment-based rewards and non-fungible tokens (Mood Badges) for achievement recognition, creating a dual-token ecosystem that incentivizes participation in emotional data collection and analysis.

## Features

### Token System
- **MOOD Token (Fungible)**: The primary utility token minted based on sentiment scores. Token amounts vary based on emotional intensity, with extreme sentiments (very positive or very negative) yielding higher rewards.
- **Mood Badge (NFT)**: Achievement-based non-fungible tokens awarded to users who reach minting milestones, representing their emotional journey on the platform.

### Sentiment-Based Minting
- Dynamic token minting algorithm that calculates rewards based on sentiment deviation from neutral (50)
- Base mint amount of 1,000,000 micro-tokens (1 MOOD with 6 decimals)
- Bonus tokens awarded proportional to sentiment intensity
- 24-hour cooldown period between mints (144 blocks)

### Sentiment Classification
- **Very Negative**: 0-20
- **Negative**: 21-40
- **Neutral**: 41-60
- **Positive**: 61-80
- **Very Positive**: 81-100

### Data Provider Network
- Oracle pattern for authorized sentiment data submission
- Reputation tracking for data providers
- Provider activation/deactivation by protocol owner

### User Profiles
- Registration-based participation system
- Historical sentiment tracking and averaging
- Mint count and badge tracking
- Block-height-based activity records

### Protocol Governance
- Owner-controlled pause functionality
- Oracle configuration management
- Provider management capabilities

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Token Standard | SIP-010 (Fungible) / SIP-009 (NFT) |
| Sentiment Scale | 0-100 |
| Base Mint Amount | 1,000,000 (1 MOOD) |
| Mint Cooldown | 144 blocks (~24 hours) |
| Badge Requirement | 5 mints minimum |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks permission |
| u101 | ERR_INVALID_SENTIMENT | Sentiment score out of range |
| u102 | ERR_INSUFFICIENT_BALANCE | Not enough tokens |
| u103 | ERR_INVALID_AMOUNT | Invalid token amount |
| u104 | ERR_ALREADY_REGISTERED | User already registered |
| u105 | ERR_NOT_REGISTERED | User not registered |
| u106 | ERR_BADGE_EXISTS | Badge already exists |
| u107 | ERR_BADGE_NOT_FOUND | Badge not found |
| u108 | ERR_COOLDOWN_ACTIVE | Mint cooldown not expired |
| u109 | ERR_INVALID_ORACLE | Invalid oracle configuration |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Stacks CLI](https://github.com/stacks-network/stacks.js) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/MoodMint.git
cd MoodMint
```

2. Navigate to the contract directory:
```bash
cd MoodMint_contract
```

3. Install dependencies and verify setup:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a User

Before minting tokens, users must register with the protocol:

```clarity
(contract-call? .MoodMint register-user)
```

### Mint Mood Tokens

Mint tokens based on your current sentiment score (0-100):

```clarity
;; Mint with a positive sentiment (75) and data hash
(contract-call? .MoodMint mint-mood-tokens u75 0x0102030405060708091011121314151617181920212223242526272829303132)
```

### Preview Mint Amount

Check how many tokens you would receive for a given sentiment:

```clarity
(contract-call? .MoodMint preview-mint-amount u85)
;; Returns: (ok u4500000) for very positive sentiment
```

### Transfer Tokens

Send MOOD tokens to another user:

```clarity
(contract-call? .MoodMint transfer-mood u500000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Mint a Mood Badge

After completing 5 mints, claim your achievement badge:

```clarity
(contract-call? .MoodMint mint-mood-badge "positive")
```

### Check User Profile

View profile information for any registered user:

```clarity
(contract-call? .MoodMint get-user-profile 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Protocol Statistics

View global protocol metrics:

```clarity
(contract-call? .MoodMint get-protocol-stats)
```

## Contract Functions Documentation

### Public Functions

#### `register-user`
Registers the caller as a participant in the MoodMint ecosystem.
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_ALREADY_REGISTERED`, `ERR_NOT_AUTHORIZED`

#### `mint-mood-tokens (sentiment-score uint) (data-hash (buff 32))`
Mints MOOD tokens based on the provided sentiment score.
- **Parameters**:
  - `sentiment-score`: uint (0-100)
  - `data-hash`: 32-byte buffer representing the emotional data hash
- **Returns**: `(ok uint)` - the amount of tokens minted
- **Errors**: `ERR_NOT_REGISTERED`, `ERR_INVALID_SENTIMENT`, `ERR_COOLDOWN_ACTIVE`, `ERR_NOT_AUTHORIZED`

#### `mint-mood-badge (sentiment-type (string-ascii 20))`
Mints an NFT badge for users with 5+ mints.
- **Parameters**:
  - `sentiment-type`: ASCII string describing the badge type
- **Returns**: `(ok uint)` - the badge ID
- **Errors**: `ERR_NOT_REGISTERED`, `ERR_NOT_AUTHORIZED`

#### `transfer-mood (amount uint) (recipient principal)`
Transfers MOOD tokens to another address.
- **Parameters**:
  - `amount`: uint - number of tokens to transfer
  - `recipient`: principal - destination address
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_INVALID_AMOUNT`, `ERR_NOT_AUTHORIZED`

#### `transfer-badge (badge-id uint) (recipient principal)`
Transfers a Mood Badge NFT to another address.
- **Parameters**:
  - `badge-id`: uint - the badge to transfer
  - `recipient`: principal - destination address
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_BADGE_NOT_FOUND`, `ERR_NOT_AUTHORIZED`

#### `register-data-provider`
Registers the caller as a sentiment data provider.
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_ALREADY_REGISTERED`

#### `submit-sentiment-data (user principal) (sentiment-score uint) (data-hash (buff 32))`
Submits sentiment data on behalf of a user (oracle pattern).
- **Parameters**:
  - `user`: principal - the user the data belongs to
  - `sentiment-score`: uint (0-100)
  - `data-hash`: 32-byte buffer
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_NOT_AUTHORIZED`, `ERR_INVALID_SENTIMENT`

#### `burn-mood-tokens (amount uint)`
Burns MOOD tokens from the caller's balance.
- **Parameters**:
  - `amount`: uint - number of tokens to burn
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_INVALID_AMOUNT`

### Admin Functions

#### `set-protocol-paused (paused bool)`
Pauses or unpauses the protocol. Owner only.
- **Parameters**:
  - `paused`: bool
- **Returns**: `(ok true)` on success

#### `set-authorized-oracle (oracle (optional principal))`
Sets the authorized oracle address. Owner only.
- **Parameters**:
  - `oracle`: optional principal
- **Returns**: `(ok true)` on success

#### `deactivate-provider (provider principal)`
Deactivates a data provider. Owner only.
- **Parameters**:
  - `provider`: principal
- **Returns**: `(ok true)` on success

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-user-profile (user)` | Get user profile data | Optional profile tuple |
| `get-mood-balance (user)` | Get MOOD token balance | uint |
| `get-total-supply` | Get total MOOD supply | uint |
| `get-sentiment-record (user, mint-id)` | Get specific mint record | Optional record tuple |
| `get-badge-info (badge-id)` | Get badge metadata | Optional metadata tuple |
| `get-badge-owner (badge-id)` | Get NFT owner | Optional principal |
| `get-protocol-stats` | Get global statistics | Stats tuple |
| `get-data-provider (provider)` | Get provider info | Optional provider tuple |
| `is-registered (user)` | Check registration status | bool |
| `check-can-mint (user)` | Check cooldown status | bool |
| `preview-mint-amount (score)` | Preview mint calculation | Response uint |
| `get-sentiment-label (score)` | Get sentiment category | Response string |

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings:
```bash
cd MoodMint_contract/settings
# Edit Testnet.toml with your deployer address
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing has been completed
2. Configure mainnet settings:
```bash
# Edit settings/Mainnet.toml with production configuration
```

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Local Development (Devnet)

1. Start a local Stacks node:
```bash
clarinet devnet start
```

2. Deploy contracts to local environment:
```bash
clarinet deployments apply --devnet
```

3. Interact with contracts via console:
```bash
clarinet console
```

## Project Structure

```
MoodMint/
├── README.md
└── MoodMint_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── MoodMint.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── tests/
```

## Security Notes

### Access Control
- The `CONTRACT_OWNER` constant is set at deployment time to `tx-sender`
- Only the contract owner can pause the protocol, manage oracles, and deactivate providers
- Users must be registered before minting tokens

### Mint Protection
- 144-block (~24 hour) cooldown prevents rapid minting abuse
- Sentiment scores are validated to be within 0-100 range
- Protocol can be paused in emergency situations

### Data Integrity
- Sentiment records include data hashes for off-chain verification
- Each mint is recorded with block height for auditability
- Global sentiment aggregation maintains running average

### Best Practices
- Always verify contract addresses before interaction
- Review transaction details before signing
- Data providers should implement off-chain validation
- Consider rate limiting for data provider submissions

### Audit Recommendations
- Conduct formal security audit before mainnet deployment
- Test all edge cases including maximum values
- Verify arithmetic operations for overflow conditions
- Review access control patterns for all admin functions

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submission.

## Support

For questions and support, please open an issue in the repository or contact the development team.
