# FundU - Decentralized Crowdfunding Platform

A fully decentralized crowdfunding smart contract built on the Stacks blockchain using Clarity. FundU enables anyone to create fundraising campaigns, accept contributions in STX, and automatically handle fund distribution or refunds based on campaign success.

## ✨ Features

### Core Functionality
- **Campaign Creation**: Create fundraising campaigns with customizable goals and deadlines
- **Secure Contributions**: Contributors can safely fund campaigns using STX tokens
- **Automatic Refunds**: Failed campaigns automatically enable refunds for all contributors
- **Success-Based Payouts**: Creators can only claim funds after reaching their goal
- **Platform Fee**: Configurable platform fee (default 2.5%) on successful campaigns
- **Campaign Management**: Creators can cancel campaigns before completion

### Security Features
- ✅ Owner-only administrative functions
- ✅ Comprehensive input validation
- ✅ Authorization checks on sensitive operations
- ✅ Protection against re-entrancy attacks
- ✅ Automatic fund locking until campaign resolution

## 🏗 Architecture

### Data Structures

#### Campaigns Map
```clarity
{
  creator: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  goal: uint,
  raised: uint,
  deadline: uint,
  active: bool,
  claimed: bool
}
```

#### Contributions Map
Tracks individual contributions per campaign and contributor.

#### Campaign Contributors Map
Maintains a registry of all contributors to each campaign.

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `platform-fee` | 250 | 2.5% fee (250/10000) on successful campaigns |
| `contract-owner` | tx-sender | Contract deployer address |

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) v16+ (optional, for testing scripts)
- Basic understanding of Clarity and Stacks blockchain

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/fundu.git
cd fundu
```

2. **Initialize Clarinet project**
```bash
clarinet new fundu-project
cd fundu-project
```

3. **Add the contract**
```bash
# Copy the FundU contract to contracts folder
cp ../fundu.clar contracts/
```

4. **Check syntax**
```bash
clarinet check
```

5. **Run tests**
```bash
clarinet test
```

## 📚 Contract Functions

### Read-Only Functions

#### `get-campaign`
Retrieves campaign details by ID.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(optional campaign-data)`

```clarity
(get-campaign u1)
```

#### `get-contribution`
Gets contribution amount for a specific contributor.

**Parameters:**
- `campaign-id` (uint): Campaign identifier
- `contributor` (principal): Contributor's address

**Returns:** `uint`

```clarity
(get-contribution u1 'ST1CONTRIBUTOR...)
```

#### `get-campaign-nonce`
Returns the next campaign ID to be assigned.

**Returns:** `uint`

```clarity
(get-campaign-nonce)
```

#### `get-platform-fee`
Returns current platform fee in basis points.

**Returns:** `uint`

```clarity
(get-platform-fee)
```

#### `is-campaign-successful`
Checks if campaign has reached its funding goal.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `bool`

```clarity
(is-campaign-successful u1)
```

#### `is-campaign-ended`
Checks if campaign deadline has passed.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `bool`

```clarity
(is-campaign-ended u1)
```

### Public Functions

#### `create-campaign`
Creates a new fundraising campaign.

**Parameters:**
- `title` (string-ascii 100): Campaign title
- `description` (string-ascii 500): Campaign description
- `goal` (uint): Funding goal in microSTX
- `duration` (uint): Campaign duration in blocks

**Returns:** `(response uint uint)` - Campaign ID on success

**Example:**
```clarity
(contract-call? .fundu create-campaign 
  "Build a Community Center" 
  "Help us build a space for local community events and activities"
  u1000000000 ;; 1000 STX goal
  u1440)      ;; ~10 days (assuming 10 min blocks)
```

#### `contribute`
Contribute STX to an active campaign.

**Parameters:**
- `campaign-id` (uint): Campaign identifier
- `amount` (uint): Contribution amount in microSTX

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .fundu contribute u1 u50000000) ;; Contribute 50 STX
```

#### `claim-funds`
Campaign creator claims funds after successful campaign.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(response uint uint)` - Payout amount on success

**Requirements:**
- Must be campaign creator
- Campaign deadline must have passed
- Goal must be reached
- Funds not already claimed

**Example:**
```clarity
(contract-call? .fundu claim-funds u1)
```

#### `refund`
Contributors claim refunds from failed campaigns.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(response uint uint)` - Refund amount on success

**Requirements:**
- Campaign deadline must have passed
- Goal must NOT be reached
- Contributor must have contributed

**Example:**
```clarity
(contract-call? .fundu refund u1)
```

#### `cancel-campaign`
Creator cancels an active campaign.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(response bool uint)`

**Requirements:**
- Must be campaign creator
- Campaign must be active

**Example:**
```clarity
(contract-call? .fundu cancel-campaign u1)
```

#### `update-platform-fee`
Updates the platform fee (admin only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (max 1000 = 10%)

**Returns:** `(response bool uint)`

**Requirements:**
- Must be contract owner
- Fee must be ≤ 10%

**Example:**
```clarity
(contract-call? .fundu update-platform-fee u300) ;; 3% fee
```

## 💡 Usage Examples

### Complete Campaign Lifecycle

#### 1. Create a Campaign
```clarity
;; Creator creates campaign with 1000 STX goal, 7 day duration
(contract-call? .fundu create-campaign 
  "Save the Ocean" 
  "Fundraising for ocean cleanup initiatives"
  u1000000000
  u1008)
;; Returns: (ok u0) - Campaign ID 0
```

#### 2. Contributors Fund the Campaign
```clarity
;; Contributor 1 contributes 300 STX
(contract-call? .fundu contribute u0 u300000000)

;; Contributor 2 contributes 500 STX
(contract-call? .fundu contribute u0 u500000000)

;; Contributor 3 contributes 300 STX
(contract-call? .fundu contribute u0 u300000000)
;; Total: 1100 STX (goal reached!)
```

#### 3. Check Campaign Status
```clarity
;; Check if successful
(is-campaign-successful u0)
;; Returns: true

;; Check if ended
(is-campaign-ended u0)
;; Returns: true (after deadline)
```

#### 4. Creator Claims Funds
```clarity
;; After deadline passes
(contract-call? .fundu claim-funds u0)
;; Returns: (ok u1072500000) - 1072.5 STX (1100 - 2.5% fee)
;; Platform receives: 27.5 STX fee
```

### Failed Campaign Example

#### 1. Create Campaign
```clarity
(contract-call? .fundu create-campaign 
  "Art Exhibition" 
  "Fund our community art gallery"
  u500000000
  u1008)
;; Returns: (ok u1)
```

#### 2. Partial Funding
```clarity
;; Only 200 STX contributed (goal: 500 STX)
(contract-call? .fundu contribute u1 u200000000)
```

#### 3. Contributors Get Refunds
```clarity
;; After deadline, contributor gets full refund
(contract-call? .fundu refund u1)
;; Returns: (ok u200000000) - Full 200 STX refunded
```

## 🔒 Security Considerations

### Access Control
- Campaign creators are the only ones who can cancel or claim their campaigns
- Only contract owner can modify platform fee
- Contributors can only refund their own contributions

### Input Validation
- All amounts must be greater than zero
- Campaign duration must be positive
- Platform fee capped at 10%
- Title and description have length limits

### Fund Safety
- Funds are held by the contract using `(as-contract tx-sender)`
- Automatic refund mechanism for failed campaigns
- No withdrawal possible until campaign resolves
- Double-claim protection with `claimed` flag

### Best Practices
- Always check campaign status before operations
- Verify deadline hasn't passed before contributing
- Test thoroughly on testnet before mainnet deployment
- Monitor campaign progress using read-only functions

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation requires contract owner |
| u101 | `err-not-found` | Campaign not found |
| u102 | `err-already-exists` | Campaign already exists |
| u103 | `err-campaign-ended` | Campaign has ended |
| u104 | `err-campaign-active` | Campaign is still active |
| u105 | `err-goal-not-reached` | Funding goal not reached |
| u106 | `err-invalid-amount` | Invalid amount provided |
| u107 | `err-unauthorized` | Unauthorized access |
| u108 | `err-already-claimed` | Funds already claimed |
| u109 | `err-no-contribution` | No contribution found |

## 🧪 Testing

### Unit Tests

Create a test file `tests/fundu_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Create campaign successfully",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('fundu', 'create-campaign', [
                types.ascii("Test Campaign"),
                types.ascii("Description"),
                types.uint(1000000000),
                types.uint(1440)
            ], deployer.address)
        ]);
        
        block.receipts[0].result.expectOk().expectUint(0);
    },
});

Clarinet.test({
    name: "Contribute to campaign",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const contributor = accounts.get('wallet_1')!;
        
        // Create campaign
        let block = chain.mineBlock([
            Tx.contractCall('fundu', 'create-campaign', [
                types.ascii("Test Campaign"),
                types.ascii("Description"),
                types.uint(1000000000),
                types.uint(1440)
            ], deployer.address)
        ]);
        
        // Contribute
        block = chain.mineBlock([
            Tx.contractCall('fundu', 'contribute', [
                types.uint(0),
                types.uint(500000000)
            ], contributor.address)
        ]);
        
        block.receipts[0].result.expectOk().expectBool(true);
    },
});
```

### Run Tests
```bash
clarinet test
```

## 📦 Deployment

### Testnet Deployment

1. **Configure Clarinet.toml**
```toml
[project]
name = "fundu"

[contracts.fundu]
path = "contracts/fundu.clar"
```

2. **Deploy to Testnet**
```bash
clarinet deploy --testnet
```

3. **Verify Deployment**
```bash
clarinet console
```

### Mainnet Deployment

⚠️ **WARNING**: Thoroughly test on testnet before mainnet deployment!

```bash
clarinet deploy --mainnet
```

## 📊 Gas Optimization

The contract is optimized for gas efficiency:
- Uses maps for O(1) lookups
- Minimal storage operations
- Efficient fund transfers
- No unnecessary loops

## 🛣 Roadmap

- [ ] Multi-milestone campaigns
- [ ] ERC20-like token rewards for contributors
- [ ] Campaign categories and tags
- [ ] Reputation system for creators
- [ ] Integration with Stacks NFTs for rewards
- [ ] Extended analytics and reporting

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines
- Follow Clarity best practices
- Add tests for new features
- Update documentation
- Ensure all tests pass