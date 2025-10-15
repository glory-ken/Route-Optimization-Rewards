# Route Optimization Rewards Smart Contract

A Clarity smart contract that incentivizes efficient delivery route completion by rewarding drivers based on their route optimization performance.

## Overview

This contract enables a decentralized rewards system for logistics and delivery operations. Drivers are rewarded with STX tokens based on how efficiently they complete their routes compared to the optimal path.

## Features

### Core Functionality
- **Route Registration**: Drivers create routes with predefined parameters (distance, waypoints, optimal distance)
- **Automated Rewards**: Smart calculation and distribution of STX rewards upon route completion
- **Performance Tracking**: Comprehensive statistics for each driver including efficiency metrics
- **Dynamic Reward System**: Tiered rewards based on efficiency performance

### Reward Calculation

The contract uses a sophisticated reward algorithm:

```
Efficiency Score = (Optimal Distance / Actual Distance) × 100

Rewards:
- ≥90% efficiency: Base + 150% bonus + distance bonus
- 75-89% efficiency: Base + distance bonus
- <75% efficiency: 50% of base reward
```

## Contract Functions

### Public Functions

#### `fund-contract (amount uint)`
Add STX to the reward pool
- **Parameters**: `amount` - STX tokens to deposit
- **Returns**: `(ok true)`

#### `create-route (distance uint, waypoints uint, optimal-distance uint)`
Register a new delivery route
- **Parameters**: 
  - `distance` - Total route distance
  - `waypoints` - Number of stops
  - `optimal-distance` - Theoretical optimal distance
- **Returns**: `(ok true)`
- **Validations**: All values must be > 0, optimal ≤ actual distance

#### `complete-route (route-id uint, actual-distance uint)`
Complete a route and claim rewards
- **Parameters**: 
  - `route-id` - Unique route identifier
  - `actual-distance` - Distance actually traveled
- **Returns**: `(ok reward-amount)`
- **Requirements**: Must be route creator, route not already completed

#### `update-base-reward (new-reward uint)` 
Update base reward amount (Owner only)
- **Parameters**: `new-reward` - New base reward in STX
- **Returns**: `(ok true)`

#### `update-efficiency-multiplier (new-multiplier uint)`
Update efficiency bonus multiplier (Owner only)
- **Parameters**: `new-multiplier` - New multiplier percentage
- **Returns**: `(ok true)`

#### `withdraw-funds (amount uint)`
Withdraw contract funds (Owner only)
- **Parameters**: `amount` - STX amount to withdraw
- **Returns**: `(ok true)`

### Read-Only Functions

#### `get-route (route-id uint)`
Retrieve complete route information
- **Returns**: Route details or none

#### `get-driver-stats (driver principal)`
Get driver performance statistics
- **Returns**: Total routes, rewards, average efficiency, best efficiency

#### `get-reward-pool`
Check current reward pool balance
- **Returns**: `(ok amount)`

#### `get-total-routes`
Get total completed routes across all drivers
- **Returns**: `(ok count)`

#### `get-contract-balance`
Check contract's STX balance
- **Returns**: `(ok balance)`

## Data Structures

### Route Record
```clarity
{
  driver: principal,
  distance: uint,
  waypoints: uint,
  optimal-distance: uint,
  completed: bool,
  efficiency-score: uint,
  reward-earned: uint,
  timestamp: uint
}
```

### Driver Statistics
```clarity
{
  total-routes: uint,
  total-rewards: uint,
  avg-efficiency: uint,
  best-efficiency: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-invalid-route | Invalid route parameters |
| u102 | err-route-exists | Route ID already exists |
| u103 | err-route-not-found | Route doesn't exist |
| u104 | err-insufficient-balance | Contract balance too low |
| u105 | err-already-completed | Route already completed |
| u106 | err-invalid-efficiency | Efficiency score out of bounds |
| u107 | err-unauthorized | Caller not authorized |

## Usage Example

### 1. Fund the Contract
```clarity
(contract-call? .route-rewards fund-contract u100000)
```

### 2. Create a Route
```clarity
(contract-call? .route-rewards create-route u5000 u10 u4500)
;; distance: 5000, waypoints: 10, optimal: 4500
```

### 3. Complete Route
```clarity
(contract-call? .route-rewards complete-route u1 u4600)
;; Efficiency: (4500/4600) × 100 = 97.8% → High reward tier
```

### 4. Check Statistics
```clarity
(contract-call? .route-rewards get-driver-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Security Features

- **Ownership Verification**: Route completion restricted to route creator
- **Double-Claim Prevention**: Routes can only be completed once
- **Balance Validation**: Ensures sufficient funds before reward distribution
- **Input Sanitization**: All parameters validated before processing
- **Owner Controls**: Critical functions restricted to contract deployer

## Deployment Configuration

Default values:
- **Base Reward**: 1,000 STX
- **Efficiency Multiplier**: 150%
- **Initial Reward Pool**: 0 (must be funded)

## Best Practices

1. **Fund Adequately**: Ensure reward pool has sufficient balance before routes are completed
2. **Realistic Optimal Distances**: Set achievable optimal distances (typically 90-95% of actual)
3. **Regular Monitoring**: Track reward pool levels and driver statistics
4. **Fair Calculations**: Optimal distance should be scientifically calculated, not arbitrary

