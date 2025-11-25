# TokenDefender

Collective insurance protecting governance token holders against voting contract exploits, delegation vulnerabilities, and proposal execution failures on the Stacks blockchain.

## Overview

TokenDefender is a decentralized insurance pool that enables governance token holders to collectively protect themselves against losses from governance-related exploits. Members stake STX tokens to create a shared defense fund, and when a member suffers a loss due to governance vulnerabilities, they can file a claim that is voted on by the community.

## Features

- **Decentralized Insurance Pool**: Community-driven protection mechanism where members collectively fund and govern the insurance pool
- **Stake-Based Membership**: Join the pool by staking a minimum of 10 STX tokens
- **Flexible Staking**: Increase your stake at any time to gain more voting power
- **Democratic Claims Process**: All claims are voted on by active members, with voting power proportional to staked amounts
- **Transparent Governance**: 60% approval threshold required for claim payouts
- **Time-Bound Voting**: One-week voting period (approximately 1,008 blocks) for each claim
- **Risk Management**: Maximum claim amount capped at 20% of total pool balance
- **Emergency Controls**: Owner-controlled emergency pause functionality for critical situations
- **Complete Claim Tracking**: Full history of claims, votes, and outcomes
- **Evidence-Based Claims**: Claims require detailed descriptions and evidence URIs

## Technical Specifications

### Blockchain
- **Network**: Stacks blockchain
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3

### Constants and Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Minimum Stake | 10 STX (10,000,000 microSTX) | Minimum amount required to join the pool |
| Voting Period | 1,008 blocks (~1 week) | Duration for voting on claims |
| Approval Threshold | 60% | Percentage of votes needed to approve a claim |
| Max Claim Percentage | 20% | Maximum claim amount as percentage of pool |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-member | Caller is not an active member |
| u102 | err-insufficient-balance | Insufficient balance for operation |
| u103 | err-claim-not-found | Claim ID does not exist |
| u104 | err-claim-expired | Voting period has ended |
| u105 | err-already-voted | Member has already voted on this claim |
| u106 | err-claim-not-pending | Claim is not in pending status |
| u107 | err-invalid-amount | Invalid amount specified |
| u108 | err-already-member | Address is already a member |
| u109 | err-claim-already-processed | Claim has already been processed |
| u110 | err-voting-period-active | Voting period is still active |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TokenDefender
```

2. Navigate to the contract directory:
```bash
cd TokenDefender_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console:
```bash
clarinet console
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Joining the Insurance Pool

To become a member of the insurance pool, stake at least 10 STX:

```clarity
;; Join with minimum stake (10 STX)
(contract-call? .TokenDefender join-pool u10000000)

;; Join with higher stake for more voting power (50 STX)
(contract-call? .TokenDefender join-pool u50000000)
```

### Increasing Your Stake

Active members can increase their stake to gain more voting power:

```clarity
;; Add 20 STX to your existing stake
(contract-call? .TokenDefender increase-stake u20000000)
```

### Filing a Claim

Members who experience governance-related losses can file a claim:

```clarity
;; File a claim for voting contract exploit
(contract-call? .TokenDefender file-claim
    u5000000  ;; Claim amount (5 STX)
    "voting-exploit"  ;; Claim type
    u"Lost funds due to re-entrancy vulnerability in governance voting contract"  ;; Description
    "https://evidence.example.com/proof.pdf"  ;; Evidence URI
)
```

### Voting on Claims

Active members vote on pending claims based on their staked amount:

```clarity
;; Vote in favor of claim #1
(contract-call? .TokenDefender vote-on-claim u1 true)

;; Vote against claim #2
(contract-call? .TokenDefender vote-on-claim u2 false)
```

### Processing Claims

After the voting period ends, anyone can process the claim to finalize the result:

```clarity
;; Process claim #1 after voting period ends
(contract-call? .TokenDefender process-claim u1)
```

### Leaving the Pool

Members can leave the pool and withdraw their stake when they have no active obligations:

```clarity
;; Leave pool and withdraw stake
(contract-call? .TokenDefender leave-pool)
```

### Reading Pool Information

Query various pool statistics:

```clarity
;; Get total pool balance
(contract-call? .TokenDefender get-pool-balance)

;; Get total member count
(contract-call? .TokenDefender get-total-members)

;; Get member information
(contract-call? .TokenDefender get-member-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get claim details
(contract-call? .TokenDefender get-claim-info u1)

;; Check voting status
(contract-call? .TokenDefender is-voting-active u1)

;; Get claim approval percentage
(contract-call? .TokenDefender get-claim-approval-percentage u1)
```

## Contract Functions Documentation

### Public Functions

#### `join-pool`
```clarity
(define-public (join-pool (stake-amount uint)))
```
Join the insurance pool by staking STX tokens.
- **Parameters**:
  - `stake-amount`: Amount to stake (minimum 10 STX)
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-amount`, `err-already-member`

#### `increase-stake`
```clarity
(define-public (increase-stake (additional-amount uint)))
```
Add more STX to your existing stake.
- **Parameters**:
  - `additional-amount`: Additional STX to stake
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member`, `err-invalid-amount`

#### `leave-pool`
```clarity
(define-public (leave-pool))
```
Leave the insurance pool and withdraw your stake.
- **Returns**: `(ok staked-amount)` with amount withdrawn
- **Errors**: `err-not-member`

#### `file-claim`
```clarity
(define-public (file-claim
    (claim-amount uint)
    (claim-type (string-ascii 50))
    (description (string-utf8 500))
    (evidence-uri (string-ascii 256))))
```
File an insurance claim for governance-related losses.
- **Parameters**:
  - `claim-amount`: Amount requested (max 20% of pool)
  - `claim-type`: Type of claim (e.g., "voting-exploit")
  - `description`: Detailed description of the incident
  - `evidence-uri`: Link to supporting evidence
- **Returns**: `(ok claim-id)` with new claim ID
- **Errors**: `err-not-member`, `err-invalid-amount`, `err-voting-period-active`

#### `vote-on-claim`
```clarity
(define-public (vote-on-claim (claim-id uint) (vote-for bool)))
```
Vote on a pending claim.
- **Parameters**:
  - `claim-id`: ID of the claim
  - `vote-for`: true to approve, false to reject
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member`, `err-claim-not-found`, `err-claim-expired`, `err-already-voted`, `err-claim-not-pending`

#### `process-claim`
```clarity
(define-public (process-claim (claim-id uint)))
```
Process a claim after the voting period ends.
- **Parameters**:
  - `claim-id`: ID of the claim to process
- **Returns**: `(ok approved)` indicating if claim was approved
- **Errors**: `err-claim-not-found`, `err-claim-already-processed`, `err-voting-period-active`

#### `toggle-emergency-pause`
```clarity
(define-public (toggle-emergency-pause))
```
Emergency pause/unpause the contract (owner only).
- **Returns**: `(ok pause-status)` with current pause state
- **Errors**: `err-owner-only`

### Read-Only Functions

#### `get-member-info`
```clarity
(define-read-only (get-member-info (member principal)))
```
Get detailed information about a member.
- **Returns**: Member data including staked-amount, joined-at, and active status

#### `get-claim-info`
```clarity
(define-read-only (get-claim-info (claim-id uint)))
```
Get detailed information about a claim.
- **Returns**: Complete claim data including votes, status, and metadata

#### `get-vote-info`
```clarity
(define-read-only (get-vote-info (claim-id uint) (voter principal)))
```
Get voting information for a specific voter on a claim.
- **Returns**: Vote data including vote direction and voting power

#### `get-pool-balance`
```clarity
(define-read-only (get-pool-balance))
```
Get the total balance of the insurance pool.
- **Returns**: `(ok balance)` in microSTX

#### `get-total-members`
```clarity
(define-read-only (get-total-members))
```
Get the total number of active members.
- **Returns**: `(ok count)` of active members

#### `get-claim-nonce`
```clarity
(define-read-only (get-claim-nonce))
```
Get the current claim counter.
- **Returns**: `(ok nonce)` representing total claims filed

#### `get-member-claim-count`
```clarity
(define-read-only (get-member-claim-count (member principal)))
```
Get the number of claims filed by a member.
- **Returns**: `(ok count)` of claims

#### `is-voting-active`
```clarity
(define-read-only (is-voting-active (claim-id uint)))
```
Check if voting is currently active for a claim.
- **Returns**: `(ok true/false)` indicating voting status

#### `get-emergency-pause-status`
```clarity
(define-read-only (get-emergency-pause-status))
```
Get the current emergency pause status.
- **Returns**: `(ok true/false)` indicating pause state

#### `get-claim-approval-percentage`
```clarity
(define-read-only (get-claim-approval-percentage (claim-id uint)))
```
Calculate the current approval percentage for a claim.
- **Returns**: `(ok percentage)` as a value from 0-100

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract TokenDefender
```

3. Test contract functions in the console.

### Testnet Deployment

1. Configure your testnet wallet credentials in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Audit the contract thoroughly and complete security testing

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Claim Types

Common claim types that can be filed:

- **voting-exploit**: Losses from vulnerabilities in voting contracts
- **delegation-vulnerability**: Issues with token delegation mechanisms
- **proposal-execution-failure**: Failed or malicious proposal executions
- **re-entrancy-attack**: Losses from re-entrancy vulnerabilities
- **governance-manipulation**: Manipulation of governance processes
- **unauthorized-access**: Unauthorized access to governance functions

## Security Notes

### For Users

1. **Due Diligence**: Always provide comprehensive evidence when filing claims
2. **Voting Responsibility**: Review all claims carefully before voting
3. **Stake Management**: Only stake amounts you can afford to lock up
4. **Claim Limits**: Individual claims are capped at 20% of the pool balance
5. **Voting Period**: You have approximately one week to vote on each claim
6. **Withdrawal Timing**: Ensure you have no pending claims before leaving the pool

### For Developers

1. **Emergency Controls**: The contract owner can pause operations in emergencies
2. **Claim Validation**: Claims are validated for amount limits and member status
3. **Vote Security**: Each member can only vote once per claim
4. **Time Locks**: Voting periods are enforced at the block level
5. **Balance Checks**: Pool balance is updated atomically with claim payouts

### Security Considerations

1. **Smart Contract Audits**: This contract should undergo professional security audits before mainnet deployment
2. **Access Control**: Owner functions are restricted to the deploying principal
3. **Re-entrancy Protection**: STX transfers use Clarity's built-in safety mechanisms
4. **Integer Overflow**: Clarity prevents integer overflow automatically
5. **State Consistency**: All state changes are atomic and revert on failure

### Known Limitations

1. **Voting Power Concentration**: Large stake holders have proportionally more influence
2. **Sybil Resistance**: Contract assumes one principal per member
3. **Evidence Verification**: Contract does not verify evidence authenticity on-chain
4. **Claim Processing**: Claims must be manually processed after voting ends
5. **Pool Liquidity**: Large approved claims can significantly reduce pool balance

## Testing

### Unit Testing

Create test files in the `tests/` directory:

```typescript
// Example test structure
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Ensure members can join pool with minimum stake",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const wallet1 = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            Tx.contractCall('TokenDefender', 'join-pool',
                [types.uint(10000000)], wallet1.address)
        ]);

        block.receipts[0].result.expectOk().expectBool(true);
    }
});
```

### Integration Testing

Test complete workflows:

1. Member joins pool
2. Member files claim
3. Multiple members vote
4. Claim is processed
5. Payout is distributed

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or support:

- Open an issue on GitHub
- Review existing documentation
- Check the Stacks blockchain documentation
- Join the Stacks community forums

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community for providing tools and resources for decentralized application development.

## Disclaimer

This smart contract is provided as-is without warranties. Users should understand the risks involved in decentralized insurance pools and governance systems. Always conduct your own research and consider obtaining professional security audits before deploying to mainnet with real funds.
