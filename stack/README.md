# RealStack Oracle Network

A decentralized oracle system for bringing real-world data to Stacks smart contracts, enabling Bitcoin-backed DeFi applications to access reliable off-chain information.

## Overview

RealStack is an oracle network built natively on Stacks that provides tamper-resistant, real-world data feeds to smart contracts. By leveraging Stacks' connection to Bitcoin, RealStack ensures data integrity and security while enabling complex DeFi applications.

### Key Features

- **Multi-Oracle Support**: Add and manage multiple authorized oracles for data redundancy
- **Price Feed Management**: Submit and query real-time price data for various assets
- **Freshness Validation**: Built-in heartbeat mechanism to ensure data isn't stale
- **Flexible Decimals**: Support for different decimal precision across assets
- **On-Chain Verification**: All oracle submissions are permanently recorded on-chain
- **Access Control**: Owner-managed oracle authorization system

## Architecture
```
┌─────────────────┐
│  Data Sources   │
│ (APIs, Nodes)   │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Oracle Nodes   │
│  (Off-chain)    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│   RealStack     │
│ Smart Contract  │
│   (On-chain)    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  DeFi dApps     │
│ (Consumers)     │
└─────────────────┘
```

## Contract Functions

### Read-Only Functions

#### `get-price`
```clarity
(get-price (asset (string-ascii 10)))
```
Returns complete price feed data for an asset including price, decimals, timestamp, oracle, and heartbeat.

#### `get-latest-price`
```clarity
(get-latest-price (asset (string-ascii 10)))
```
Returns just the price value for quick lookups.

#### `is-price-fresh`
```clarity
(is-price-fresh (asset (string-ascii 10)))
```
Validates whether the price data is within the heartbeat window.

#### `get-oracle-info`
```clarity
(get-oracle-info (oracle principal))
```
Returns oracle status, submission count, and last update time.

#### `get-oracle-count`
```clarity
(get-oracle-count)
```
Returns the total number of active oracles.

### Public Functions (Oracle Management)

#### `add-oracle`
```clarity
(add-oracle (oracle principal))
```
**Owner only.** Authorizes a new oracle to submit data.

#### `remove-oracle`
```clarity
(remove-oracle (oracle principal))
```
**Owner only.** Deactivates an oracle.

### Public Functions (Data Submission)

#### `submit-price`
```clarity
(submit-price (asset (string-ascii 10)) (price uint) (decimals uint))
```
**Oracles only.** Submit price data for an asset using default heartbeat.

#### `submit-batch-prices`
```clarity
(submit-batch-prices (asset (string-ascii 10)) (price uint) (decimals uint) (heartbeat uint))
```
**Oracles only.** Submit price data with custom heartbeat interval.

### Public Functions (Configuration)

#### `set-default-heartbeat`
```clarity
(set-default-heartbeat (new-heartbeat uint))
```
**Owner only.** Update the default heartbeat duration (in blocks).

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js v16+ (for running oracle nodes)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/fred1141/RealStack.git
cd realstack
```

2. Initialize Clarinet project:
```bash
clarinet integrate
```

3. Run tests:
```bash
clarinet test
```

4. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Usage Examples

### For Smart Contract Developers
```clarity
;; Get BTC/USD price in your contract
(define-public (execute-trade)
    (let (
        (btc-price (unwrap! 
            (contract-call? .realstack-oracle get-latest-price "BTC") 
            (err u500)
        ))
    )
        ;; Use price for calculations
        (ok btc-price)
    )
)

;; Validate price freshness before using
(define-public (safe-price-check)
    (let (
        (is-fresh (unwrap! 
            (contract-call? .realstack-oracle is-price-fresh "ETH") 
            (err u501)
        ))
    )
        (asserts! is-fresh (err u502))
        (contract-call? .realstack-oracle get-latest-price "ETH")
    )
)
```

### For Oracle Operators
```bash
# Submit price data (example using clarinet console)
(contract-call? .realstack-oracle submit-price "BTC" u4500000 u6)
# Price: $45,000.00 (with 6 decimals)

# Submit with custom heartbeat (7200 blocks ≈ 2 hours)
(contract-call? .realstack-oracle submit-batch-prices "ETH" u320000 u6 u7200)
```

## Supported Assets

Currently, RealStack can support any asset with a 10-character or shorter ticker symbol:

- **Cryptocurrencies**: BTC, ETH, STX, etc.
- **Fiat Currencies**: USD, EUR, GBP, etc.
- **Commodities**: GOLD, SILVER, OIL, etc.
- **Custom Assets**: Any tokenized asset

## Security Considerations

1. **Oracle Trust**: Initially, the contract owner controls oracle authorization. Consider implementing multi-sig or DAO governance for production.

2. **Data Freshness**: Always check `is-price-fresh` before using price data in critical operations.

3. **Price Manipulation**: Single-oracle submissions can be manipulated. For production, implement median aggregation from multiple oracles.

4. **Decimal Precision**: Ensure your contract handles decimals correctly when using price data.

## Roadmap

- [ ] Multi-oracle price aggregation (median/average)
- [ ] Staking mechanism for oracle reputation
- [ ] Slashing for malicious oracles
- [ ] DAO governance for oracle management
- [ ] Cross-chain price feeds
- [ ] Historical price data queries
- [ ] Subscription-based data access
- [ ] Oracle reputation scoring