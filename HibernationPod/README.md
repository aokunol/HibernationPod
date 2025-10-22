# HibernationPod - Biological Asset Dormancy System

## Overview

HibernationPod is a time-locked asset management smart contract built on the Stacks blockchain. Using a creative medical/biological metaphor, it allows users to "hibernate" their STX tokens for predetermined periods with optional emergency recovery mechanisms through assigned "medics" (trusted recovery addresses).

Think of it as a sophisticated crypto savings account meets time-lock meets dead man's switch.

## Problem Statement

Cryptocurrency holders face several challenges:
- **Impulsive spending**: Easy access to funds leads to poor financial decisions
- **Security concerns**: Hot wallets are vulnerable to theft
- **Inheritance issues**: What happens to crypto if something happens to you?
- **Forced HODL**: Sometimes you need to lock yourself out of your assets
- **Recovery mechanisms**: No trusted fallback when you lose access

HibernationPod provides a blockchain-native solution that combines time-locking, voluntary commitment, and emergency recovery.

## Features

### 🎯 Core Capabilities
- **Time-Locked Hibernation**: Lock STX for 144 to 52,560 blocks (~1 day to 1 year)
- **Reserve Storage**: Deposit STX into your pod during hibernation
- **Emergency Medic System**: Assign trusted recovery addresses
- **Awakening Windows**: Grace periods for revival after hibernation ends
- **Pulse Checks**: Update vitals to prove you're still active
- **Sleep Extension**: Prolong hibernation without awakening
- **Emergency Revival**: Medic-assisted recovery after inactivity

### 🔒 Security Features
- Self-custody with time-locks
- Optional trusted recovery mechanism
- Medic status controls
- Inactivity detection
- All operations on-chain and transparent

## Technical Specifications

- **Blockchain**: Stacks (Clarity Smart Contract)
- **Min Hibernation**: 144 blocks (~1 day)
- **Max Hibernation**: 52,560 blocks (~1 year)
- **Min Awakening Window**: 144 blocks (~1 day)
- **Default Window**: 4,320 blocks (~30 days)
- **Contract Size**: ~170 lines
- **Error Codes**: 100-110

## Medical Metaphor Explained

| Medical Term | Crypto Meaning |
|--------------|----------------|
| Hibernation Pod | Time-locked account |
| Sleeper | Token holder |
| Medic | Trusted recovery address |
| Sleep Cycles | Lock duration (blocks) |
| Awakening Block | Unlock timestamp |
| Reserves | Locked STX balance |
| Vitals | Last activity timestamp |
| Pulse Check | Proof of life update |
| Emergency Revival | Medic-initiated recovery |
| Awakening Window | Grace period after unlock |

## Smart Contract Architecture

### Data Structures

```clarity
hibernation-pods map:
  - sleeper (principal): User's address
  - reserves (uint): Locked STX amount
  - awakening-block (uint): When hibernation ends
  - sleep-cycles (uint): Total lock duration
  - medic (optional principal): Recovery address
  - medic-status (uint): ON-DUTY (1) or OFF-DUTY (0)
  - awakening-window (uint): Grace period length
  - last-vitals (uint): Last activity block
```

### Constants

```clarity
MIN-HIBERNATION: 144 blocks (~1 day)
MAX-HIBERNATION: 52,560 blocks (~365 days)
MIN-AWAKENING-WINDOW: 144 blocks (~1 day)
DEFAULT-AWAKENING-WINDOW: 4,320 blocks (~30 days)
MEDIC-ON-DUTY: 1
MEDIC-OFF-DUTY: 0
```

## Function Reference

### Diagnostic Functions (Read-Only)

#### `check-vitals`
Get complete pod information for a sleeper.

**Parameters:**
- `sleeper` (principal): Address to check

**Returns:** Pod data or none

**Example:**
```clarity
(contract-call? .hibernationpod check-vitals 'ST1SLEEPER...)
;; Returns: {reserves: u10000000, awakening-block: u12345, ...}
```

#### `is-awake`
Check if hibernation period has ended.

**Parameters:**
- `sleeper` (principal): Address to check

**Returns:** `true` if awake, `false` if still sleeping

**Example:**
```clarity
(contract-call? .hibernationpod is-awake 'ST1SLEEPER...)
;; Returns: true or false
```

#### `sleep-countdown`
Get remaining blocks until awakening.

**Parameters:**
- `sleeper` (principal): Address to check

**Returns:** Blocks remaining (0 if awake)

**Example:**
```clarity
(contract-call? .hibernationpod sleep-countdown 'ST1SLEEPER...)
;; Returns: u1000 (blocks until awakening)
```

#### `can-medic-revive`
Check if medic can perform emergency revival.

**Parameters:**
- `sleeper` (principal): Pod owner address
- `medic` (principal): Potential medic address

**Returns:** `true` if revival authorized, `false` otherwise

**Conditions for revival:**
- Medic must be assigned to this pod
- Medic status must be ON-DUTY
- Either awakening window has passed OR last vitals are old

**Example:**
```clarity
(contract-call? .hibernationpod can-medic-revive 
  'ST1SLEEPER... 
  'ST1MEDIC...)
;; Returns: true or false
```

### Medical Procedures (Public Functions)

#### `enter-hibernation`
Create a new hibernation pod and lock yourself in.

**Parameters:**
- `sleep-cycles` (uint): Hibernation duration in blocks (144-52,560)
- `medic` (optional principal): Recovery address (can be `none`)
- `awakening-window` (uint): Grace period after awakening (min 144)

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; 30-day hibernation with medic and default window
(contract-call? .hibernationpod enter-hibernation 
  u4320 
  (some 'ST1MEDIC...) 
  u4320)

;; 90-day hibernation without medic
(contract-call? .hibernationpod enter-hibernation 
  u12960 
  none 
  u4320)

;; 1-year hibernation with 60-day window
(contract-call? .hibernationpod enter-hibernation 
  u52560 
  (some 'ST1MEDIC...) 
  u8640)
```

**Requirements:**
- Must not have existing active pod
- Sleep cycles must be 144-52,560 blocks
- If window < 144, defaults to 4,320 blocks

**Use Cases:**
- Long-term HODL commitment
- Savings discipline
- Protection from impulsive trading
- Estate planning setup

#### `prolong-sleep`
Extend hibernation duration without awakening.

**Parameters:**
- `extra-cycles` (uint): Additional blocks to sleep (min 144)

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Add 30 more days to hibernation
(contract-call? .hibernationpod prolong-sleep u4320)

;; Add 7 days
(contract-call? .hibernationpod prolong-sleep u1008)
```

**Requirements:**
- Must have active pod
- Extra cycles must be ≥ 144 blocks
- Total cycles must not exceed 52,560 blocks

**Use Cases:**
- Market downturn protection
- Extended HODL strategy
- Avoiding temptation during volatility

#### `assign-medic`
Set or change your emergency recovery address.

**Parameters:**
- `new-medic` (optional principal): New medic address or `none`

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Assign a medic
(contract-call? .hibernationpod assign-medic 
  (some 'ST1MEDIC...))

;; Remove medic
(contract-call? .hibernationpod assign-medic none)

;; Change medic
(contract-call? .hibernationpod assign-medic 
  (some 'ST1NEW-MEDIC...))
```

**Requirements:**
- Must have active pod

**Use Cases:**
- Estate planning
- Trusted recovery setup
- Changing beneficiaries
- Family inheritance planning

#### `store-reserves`
Deposit STX into your hibernation pod.

**Parameters:**
- `amount` (uint): Amount in microSTX to lock

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Lock 10 STX
(contract-call? .hibernationpod store-reserves u10000000)

;; Lock 100 STX
(contract-call? .hibernationpod store-reserves u100000000)
```

**Requirements:**
- Must have active pod
- Must have sufficient STX balance

**Use Cases:**
- Gradual savings accumulation
- DCA into locked position
- Forced savings program

#### `withdraw-reserves`
Withdraw STX after awakening.

**Parameters:**
- `amount` (uint): Amount in microSTX to withdraw

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Withdraw 5 STX
(contract-call? .hibernationpod withdraw-reserves u5000000)

;; Withdraw all (if reserves = 100 STX)
(contract-call? .hibernationpod withdraw-reserves u100000000)
```

**Requirements:**
- Must have active pod
- Must be past awakening-block
- Amount must not exceed reserves

**Use Cases:**
- Accessing savings after lock period
- Partial withdrawals
- Gradual liquidation

#### `emergency-revival`
Medic-initiated recovery of a pod's reserves.

**Parameters:**
- `sleeper` (principal): Pod owner to revive

**Returns:** `(ok true)` on success, deletes pod

**Example:**
```clarity
;; As medic, revive inactive sleeper
(contract-call? .hibernationpod emergency-revival 'ST1SLEEPER...)
```

**Requirements:**
- Must be called by assigned medic
- Medic status must be ON-DUTY
- Either:
  - Awakening window has fully passed, OR
  - Last vitals are older than awakening window

**Effects:**
- Transfers all reserves to medic
- Deletes the pod entirely

**Use Cases:**
- Inheritance execution
- Account recovery after loss
- Dead man's switch activation

#### `pulse-check`
Update last-vitals to prove you're still active.

**Parameters:** None

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Regular check-in
(contract-call? .hibernationpod pulse-check)
```

**Requirements:**
- Must have active pod

**Use Cases:**
- Preventing medic revival
- Proving continued access
- Regular maintenance

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-DIAGNOSIS-FAILED | Not authorized for this operation |
| 101 | ERR-POD-MISSING | No hibernation pod exists |
| 102 | ERR-POD-OCCUPIED | Pod already exists for this address |
| 103 | ERR-STILL-SLEEPING | Hibernation period not yet complete |
| 104 | ERR-AWAKENING-FAILED | Cannot wake up (unused) |
| 105 | ERR-RESERVES-LOW | Insufficient reserves for withdrawal |
| 106 | ERR-INVALID-HIBERNATION | Sleep cycles out of valid range |
| 107 | ERR-INVALID-EXTENSION | Extension period too short |
| 109 | ERR-NO-MEDIC | No medic assigned to pod |
| 110 | ERR-MEDIC-UNAVAILABLE | Medic status is OFF-DUTY |

## Usage Examples

### Example 1: Simple Savings Lock

```clarity
;; Lock 50 STX for 6 months without medic
;; 1. Enter hibernation (180 days ≈ 25,920 blocks)
(contract-call? .hibernationpod enter-hibernation 
  u25920 
  none 
  u4320)

;; 2. Deposit funds immediately
(contract-call? .hibernationpod store-reserves u50000000)

;; 3. Add more funds during hibernation
(contract-call? .hibernationpod store-reserves u10000000)

;; 4. Wait 6 months...

;; 5. Check if awake
(contract-call? .hibernationpod is-awake 'ST1MYSELF...)
;; Returns: true

;; 6. Withdraw all funds
(contract-call? .hibernationpod withdraw-reserves u60000000)
```

### Example 2: Estate Planning with Medic

```clarity
;; Setup inheritance mechanism
;; 1. Enter hibernation with spouse as medic (1 year)
(contract-call? .hibernationpod enter-hibernation 
  u52560 
  (some 'ST1SPOUSE...) 
  u8640) ;; 60-day window

;; 2. Lock significant funds
(contract-call? .hibernationpod store-reserves u1000000000) ;; 1000 STX

;; 3. Regular pulse checks (monthly)
(contract-call? .hibernationpod pulse-check)

;; 4. If you become incapacitated...
;; Spouse (medic) can revive after window passes or if no pulse checks

;; As medic (ST1SPOUSE...):
(contract-call? .hibernationpod emergency-revival 'ST1OWNER...)
;; Transfers all reserves to spouse
```

### Example 3: Bear Market Protection

```clarity
;; Protect yourself from panic selling
;; 1. Enter hibernation during market downturn (90 days)
(contract-call? .hibernationpod enter-hibernation 
  u12960 
  none 
  u2160) ;; 15-day window

;; 2. Lock your holdings
(contract-call? .hibernationpod store-reserves u500000000)

;; 3. If market gets worse, extend lock
(contract-call? .hibernationpod prolong-sleep u4320) ;; +30 days

;; 4. Regular pulse checks to maintain control
(contract-call? .hibernationpod pulse-check)

;; 5. After recovery period, access funds
(contract-call? .hibernationpod withdraw-reserves u500000000)
```

### Example 4: DCA Savings Strategy

```clarity
;; Setup automated savings
;; 1. Enter long hibernation (1 year)
(contract-call? .hibernationpod enter-hibernation 
  u52560 
  (some 'ST1BENEFICIARY...) 
  u4320)

;; 2. Weekly deposits (automated via script)
;; Week 1
(contract-call? .hibernationpod store-reserves u5000000)

;; Week 2
(contract-call? .hibernationpod store-reserves u5000000)

;; ... continue weekly ...

;; 3. Monthly pulse checks
(contract-call? .hibernationpod pulse-check)

;; 4. After 1 year, substantial savings accumulated
(contract-call? .hibernationpod check-vitals 'ST1MYSELF...)
;; Shows: reserves: u260000000 (52 weeks × 5 STX)
```

### Example 5: Trust Fund Setup

```clarity
;; Parent locks funds for child
;; 1. Parent enters hibernation with child as medic
(contract-call? .hibernationpod enter-hibernation 
  u52560  ;; 1 year minimum
  (some 'ST1CHILD...) 
  u8640)  ;; 60-day window

;; 2. Fund the trust
(contract-call? .hibernationpod store-reserves u5000000000) ;; 5000 STX

;; 3. Parent regularly checks pulse (proves they're alive)
(contract-call? .hibernationpod pulse-check)

;; 4. If parent stops checking for 60+ days...
;; Child can execute emergency revival
(contract-call? .hibernationpod emergency-revival 'ST1PARENT...)
```

## Block Time Conversions

Stacks blocks are produced approximately every 10 minutes. Use these conversions for planning:

| Duration | Approximate Blocks | Exact Calculation |
|----------|-------------------|-------------------|
| 1 hour | 6 blocks | 60 min ÷ 10 |
| 1 day | 144 blocks | 24 × 6 |
| 1 week | 1,008 blocks | 7 × 144 |
| 30 days | 4,320 blocks | 30 × 144 |
| 90 days | 12,960 blocks | 90 × 144 |
| 180 days | 25,920 blocks | 180 × 144 |
| 365 days | 52,560 blocks | 365 × 144 |

**Note**: Actual times may vary slightly due to Bitcoin anchor blocks.

## Deployment Guide

### Prerequisites
- Stacks wallet with STX
- Clarinet CLI or Hiro Platform access
- Understanding of time-lock concepts

### Deployment Steps

1. **Setup Project**
```bash
clarinet new hibernation-system
cd hibernation-system
```

2. **Add Contract**
```bash
# Copy hibernationpod.clar to contracts/
clarinet check
```

3. **Test Thoroughly**
```bash
clarinet test
```

4. **Deploy to Testnet**
```bash
clarinet deploy --testnet
```

5. **Test with Real Scenarios**
Test all functions with testnet STX

6. **Deploy to Mainnet**
```bash
clarinet deploy --mainnet
```