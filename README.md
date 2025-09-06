# Random Number Generator Smart Contract

A robust and secure random number generator (RNG) smart contract for the Stacks blockchain, written in Clarity. This contract provides cryptographically secure random number generation with multiple entropy sources, configurable parameters, and comprehensive security features.

## Features

### 🎲 Random Number Generation
- **Basic RNG**: Generate random numbers within specified ranges
- **Secure RNG**: Enhanced randomness with user-provided seeds
- **Preview Mode**: Test random generation without consuming entropy
- **Range Validation**: Automatic validation of min/max parameters

### 🔒 Security & Access Control
- **Owner-based Authorization**: Contract owner has full administrative control
- **Authorized Callers**: Granular permission system for specific functions
- **Input Validation**: All user inputs are validated to prevent abuse
- **Pause Functionality**: Emergency pause mechanism for contract operations

### 📊 Entropy Management
- **Multiple Entropy Sources**: Block height, burn block height, STX liquid supply
- **Entropy Pool**: Accumulated randomness from various blockchain sources
- **Minimum Threshold**: Configurable minimum entropy required for generation
- **Manual Entropy Addition**: Allow users to contribute additional entropy

### ⏱️ Rate Limiting & History
- **Cooldown Periods**: Configurable delays between requests per user
- **Request History**: Complete audit trail of all random number generations
- **User Tracking**: Monitor last request times for each user

## Contract Functions

### Public Functions

#### `generate-random(min-val: uint, max-val: uint) -> (response uint uint)`
Generates a random number between min-val (inclusive) and max-val (exclusive).

**Requirements:**
- Contract must not be paused
- Sufficient entropy in pool
- Cooldown period must have elapsed
- Valid range (min < max)

#### `generate-secure-random(min-val: uint, max-val: uint, user-seed: uint) -> (response uint uint)`
Enhanced random generation with user-provided seed for additional entropy.

**Parameters:**
- `user-seed`: Must be greater than 0

#### `add-entropy(additional-entropy: uint) -> (response bool uint)`
Allows users to contribute additional entropy to the pool.

**Validation:**
- Entropy must be between 1 and 1,000,000

### Read-Only Functions

#### `preview-random(min-val: uint, max-val: uint) -> (response uint uint)`
Preview what a random number would be without consuming entropy or updating state.

#### `get-contract-info() -> {paused: bool, entropy-pool: uint, nonce: uint, min-threshold: uint, cooldown: uint}`
Returns current contract configuration and state.

#### `get-user-last-request(user: principal) -> (optional uint)`
Get the block height of a user's last request.

#### `get-request-history(request-id: uint) -> (optional {requester: principal, result: uint, block-height: uint})`
Retrieve historical request data by request ID.

#### `is-caller-authorized(caller: principal) -> bool`
Check if a principal is authorized to call admin functions.

### Admin Functions (Owner Only)

#### `initialize-contract() -> (response bool uint)`
Initialize the contract with initial entropy. **Must be called once after deployment.**

#### `set-authorized-caller(caller: principal, authorized: bool) -> (response bool uint)`
Grant or revoke authorization for specific principals.

#### `toggle-contract-pause() -> (response bool uint)`
Pause or unpause contract operations.

#### `update-min-entropy-threshold(new-threshold: uint) -> (response bool uint)`
Update minimum entropy required for random generation.

**Validation:**
- Threshold must be between 100 and 10,000,000

#### `update-cooldown-period(new-cooldown: uint) -> (response bool uint)`
Update cooldown period between user requests.

**Validation:**
- Cooldown must be between 1 and 1,000 blocks

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR_UNAUTHORIZED` | Caller not authorized |
| 101 | `ERR_INVALID_RANGE` | Invalid parameter range |
| 102 | `ERR_INSUFFICIENT_ENTROPY` | Not enough entropy in pool |
| 103 | `ERR_PAUSED` | Contract is paused |
| 104 | `ERR_INVALID_SEED` | Invalid user seed provided |
| 105 | `ERR_COOLDOWN_ACTIVE` | User cooldown period active |
| 106 | `ERR_ALREADY_INITIALIZED` | Contract already initialized |

## Usage Examples

### Basic Random Number Generation
```clarity
;; Generate random number between 1 and 100
(contract-call? .random-number-generator generate-random u1 u101)
