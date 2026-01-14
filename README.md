# CarbonVault

A decentralized carbon removal protocol for tokenizing direct air capture technology, atmospheric remediation infrastructure, and decarbonization advancement on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

CarbonVault is a comprehensive smart contract system that enables the tokenization of carbon removal credits through verified direct air capture (DAC) infrastructure. The protocol creates a transparent, auditable marketplace for carbon credits while ensuring verification through a multi-verifier system.

The protocol supports three types of carbon vaults:
- **Direct Air Capture (DAC)** - Facilities that directly capture CO2 from the atmosphere
- **Remediation Infrastructure** - Supporting infrastructure for atmospheric remediation
- **Decarbonization Advancement** - Projects advancing decarbonization technology

## Features

### Carbon Credit Token (Fungible Token)
- Represents verified carbon removal
- 1 million credits minted per verified ton of carbon captured
- Transferable between accounts
- Purchasable with STX
- Retirable for permanent removal from circulation

### Carbon Vault NFT (Non-Fungible Token)
- Represents ownership in DAC infrastructure
- Transferable vault ownership
- Linked to carbon capture capacity and verification status

### Multi-Verifier System
- Independent verifiers validate carbon capture claims
- Configurable verification threshold (default: 3 verifiers)
- Reputation tracking for verifiers
- Credits only minted after threshold verification is achieved

### Treasury Management
- Protocol collects STX from credit purchases
- Owner-controlled treasury withdrawals
- Transparent balance tracking

### Retirement Records
- Permanent on-chain record of retired credits
- Purpose documentation for each retirement
- Immutable proof of carbon offset

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Max Carbon Credit Supply | 1,000,000,000,000 (1 trillion) |
| Credits per Ton | 1,000,000 |
| Default Carbon Price | 50 STX per ton |
| Minimum Purchase | 1 STX (1,000,000 micro-STX) |
| Default Verification Threshold | 3 verifiers |
| Verification Cooldown | 144 blocks (~24 hours) |

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Amount specified is invalid |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u103 | ERR-VAULT-NOT-FOUND | Vault ID does not exist |
| u104 | ERR-VAULT-INACTIVE | Vault or protocol is inactive |
| u105 | ERR-ALREADY-VERIFIED | Verifier has already verified this vault |
| u106 | ERR-NOT-VERIFIED | Entity is not a verified verifier |
| u107 | ERR-INVALID-VAULT-TYPE | Invalid vault type specified |
| u108 | ERR-COOLDOWN-ACTIVE | Cooldown period is still active |
| u109 | ERR-MAX-SUPPLY-REACHED | Maximum token supply reached |
| u110 | ERR-TRANSFER-FAILED | Token transfer failed |
| u111 | ERR-INVALID-RECIPIENT | Invalid recipient address |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/understand-stacks/command-line-interface) - For deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CarbonVault.git
cd CarbonVault
```

2. Install dependencies:
```bash
cd CarbonVault_contract
clarinet requirements
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Creating a Carbon Vault

```clarity
;; Create a Direct Air Capture vault
(contract-call? .CarbonVault create-vault
    u1                              ;; vault-type: DAC
    "Alpine DAC Facility"           ;; name
    "Swiss Alps, Switzerland"       ;; location
    u10000                          ;; capacity-tons
)
```

### Recording Carbon Capture

```clarity
;; Record 500 tons of carbon captured in vault #1
(contract-call? .CarbonVault record-carbon-capture u1 u500)
```

### Verifying Carbon Capture (Verifiers Only)

```clarity
;; Verify 500 tons captured in vault #1
(contract-call? .CarbonVault verify-carbon-capture u1 u500)
```

### Purchasing Carbon Credits

```clarity
;; Purchase credits with 100 STX
(contract-call? .CarbonVault purchase-credits u100000000)
```

### Transferring Credits

```clarity
;; Transfer 1000 credits to another address
(contract-call? .CarbonVault transfer-credits u1000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9XJP0Z)
```

### Retiring Credits

```clarity
;; Retire 500 credits for carbon offsetting
(contract-call? .CarbonVault retire-credits
    u500
    "Corporate carbon neutrality commitment 2024"
)
```

### Querying Vault Information

```clarity
;; Get vault details
(contract-call? .CarbonVault get-vault u1)

;; Check if vault is verified
(contract-call? .CarbonVault is-vault-verified u1)

;; Get user statistics
(contract-call? .CarbonVault get-user-stats tx-sender)

;; Get total carbon removed
(contract-call? .CarbonVault get-total-carbon-removed)
```

## Contract Functions

### Public Functions

#### Vault Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-vault` | vault-type, name, location, capacity-tons | Create a new carbon vault with NFT ownership |
| `record-carbon-capture` | vault-id, tons-captured | Record carbon captured in a vault (owner only) |
| `transfer-vault` | vault-id, new-owner | Transfer vault ownership to another address |

#### Verification

| Function | Parameters | Description |
|----------|------------|-------------|
| `verify-carbon-capture` | vault-id, verified-tons | Verify carbon capture (verifiers only) |

#### Credit Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer-credits` | amount, recipient | Transfer carbon credits to another address |
| `retire-credits` | amount, purpose | Permanently retire credits with documented purpose |
| `purchase-credits` | stx-amount | Purchase carbon credits with STX |

### Admin Functions (Owner Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-verifier` | verifier-address | Add a new verifier to the protocol |
| `remove-verifier` | verifier-address | Deactivate an existing verifier |
| `set-carbon-price` | new-price | Update the carbon price per ton |
| `set-verification-threshold` | new-threshold | Update required verifier count |
| `set-protocol-paused` | paused | Pause or unpause the protocol |
| `deactivate-vault` | vault-id | Deactivate a specific vault |
| `withdraw-treasury` | amount, recipient | Withdraw funds from treasury |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-vault` | vault-id | Vault details or none |
| `get-user-stats` | user | User statistics or none |
| `get-verifier` | verifier-address | Verifier info or none |
| `get-credit-balance` | account | Credit balance (uint) |
| `get-total-supply` | - | Total credits in circulation |
| `get-total-carbon-removed` | - | Total tons removed globally |
| `get-total-vaults` | - | Total vault count |
| `get-carbon-price` | - | Current price per ton |
| `get-verification-threshold` | - | Required verifier count |
| `is-paused` | - | Protocol pause status |
| `get-treasury-balance` | - | Treasury STX balance |
| `get-retirement-record` | retirement-id | Retirement details |
| `get-total-retirements` | - | Total retirement count |
| `is-vault-verified` | vault-id | Verification status |
| `get-vault-owner` | vault-id | Vault owner principal |
| `get-vault-nft-owner` | vault-id | NFT owner principal |
| `calculate-credits-for-stx` | stx-amount | Estimated credits |
| `get-contract-owner` | - | Contract owner principal |

## Deployment Guide

### Testnet Deployment

1. Configure your deployment wallet in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update `Clarinet.toml` with mainnet configuration

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. Add initial verifiers:
```clarity
(contract-call? .CarbonVault add-verifier 'SP_VERIFIER_ADDRESS_1)
(contract-call? .CarbonVault add-verifier 'SP_VERIFIER_ADDRESS_2)
(contract-call? .CarbonVault add-verifier 'SP_VERIFIER_ADDRESS_3)
```

2. Configure initial parameters (if different from defaults):
```clarity
(contract-call? .CarbonVault set-carbon-price u75000000)  ;; 75 STX per ton
(contract-call? .CarbonVault set-verification-threshold u5)
```

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive access to admin functions including adding/removing verifiers, updating prices, pausing the protocol, and withdrawing treasury funds
- **Verifiers**: Can only verify carbon capture; cannot mint credits directly
- **Vault Owners**: Can only record carbon capture for their own vaults
- **Users**: Can transfer, purchase, and retire their own credits

### Important Considerations

1. **Verification System**: Credits are only minted after the verification threshold is met. Ensure adequate verifier diversity to prevent collusion.

2. **Protocol Pause**: The contract owner can pause all protocol operations. This is a safety mechanism for emergency situations.

3. **Immutable Owner**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is properly secured.

4. **Treasury Security**: Treasury funds can only be withdrawn by the contract owner. Implement multi-sig or DAO governance for production deployments.

5. **Supply Cap**: The maximum carbon credit supply is capped at 1 trillion tokens. Monitor supply levels to ensure availability.

6. **No Reentrancy**: The contract follows checks-effects-interactions pattern to prevent reentrancy attacks.

7. **Integer Overflow**: Clarity's native uint type prevents overflow, and explicit checks are in place for supply limits.

### Audit Recommendations

Before mainnet deployment:
- Conduct a professional smart contract audit
- Perform extensive testnet testing
- Implement monitoring for unusual activity
- Establish incident response procedures

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue or submit a pull request.
