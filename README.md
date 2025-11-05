# Decision Fatigue Automation Suite

**Automates choosing not to choose.**

## Overview

The Decision Fatigue Automation Suite is a revolutionary smart contract system built on the Stacks blockchain using Clarity. It solves the modern developer's paradox: when faced with too many choices, the best choice is often to automate the decision-making process itself.

This suite tackles decision fatigue through two complementary approaches:

1. **Proliferating options** until the choice becomes meaningless
2. **Abstracting randomness** until it becomes enterprise-grade

## Architecture

### Smart Contracts

#### 1. Option Proliferation Engine

The Option Proliferation Engine solves the problem of having too few frameworks by generating even more frameworks. When you can't decide between React and Vue, why not generate 50 additional meta-frameworks to consider?

**Key Features:**
- Framework metadata registry
- Exponential option generation
- Decision paralysis metrics
- Complexity score tracking

**Core Functionality:**
- Register new frameworks with proliferation factors
- Generate derivative frameworks automatically
- Track decision complexity over time
- Query framework hierarchies

#### 2. Coin Flip Abstraction Layer

The Coin Flip Abstraction Layer provides enterprise-grade infrastructure for binary decisions. It wraps the ancient practice of coin flipping in modern distributed systems patterns including retries, tracing, and comprehensive observability.

**Key Features:**
- Cryptographically secure randomness
- Retry logic with exponential backoff
- Comprehensive flip history and tracing
- Statistical analysis and bias detection

**Core Functionality:**
- Execute coin flips with full auditability
- Retry failed decisions automatically
- Track flip history per principal
- Calculate fairness metrics

## Use Cases

### For Framework Architects
- **Problem:** Can't decide between 2 JavaScript frameworks
- **Solution:** Generate 50 more options until the choice becomes obviously absurd
- **Result:** Paralysis acceptance and enlightenment

### For Decision Engineers  
- **Problem:** Need to make a binary choice with enterprise compliance
- **Solution:** Use gRPC-style abstraction over heads/tails with full observability
- **Result:** Simple randomness with complicated infrastructure

### For Complexity Enthusiasts
- **Problem:** Life is too simple
- **Solution:** Deploy both contracts and watch the option space explode
- **Result:** Maximum cognitive overhead achieved

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest + Clarinet SDK

## Project Structure

```
Decision-Fatigue-Automation-Suite/
├── contracts/
│   ├── option-proliferation-engine.clar
│   └── coin-flip-abstraction-layer.clar
├── tests/
│   ├── option-proliferation-engine.test.ts
│   └── coin-flip-abstraction-layer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ for testing
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/johnson85447-cpu/Decision-Fatigue-Automation-Suite.git
cd Decision-Fatigue-Automation-Suite

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate

# Run specific contract tests
npm test -- option-proliferation-engine
```

## Contract Interactions

### Option Proliferation Engine

```clarity
;; Register a new framework
(contract-call? .option-proliferation-engine register-framework 
  "React" 
  "A JavaScript library for building user interfaces" 
  u8)

;; Generate derivative frameworks
(contract-call? .option-proliferation-engine proliferate-options u1)

;; Query the chaos
(contract-call? .option-proliferation-engine get-complexity-score tx-sender)
```

### Coin Flip Abstraction Layer

```clarity
;; Execute an enterprise-grade coin flip
(contract-call? .coin-flip-abstraction-layer flip-coin "Choose framework")

;; Retry with exponential backoff
(contract-call? .coin-flip-abstraction-layer retry-flip u1 u3)

;; Analyze your decision history
(contract-call? .coin-flip-abstraction-layer get-flip-statistics tx-sender)
```

## Philosophy

This project is a meditation on modern software development, where:
- Simple problems receive complex solutions
- Binary choices require distributed systems
- Choosing between two options generates fifty more
- Randomness demands enterprise architecture

It serves as both a functional smart contract system and a commentary on analysis paralysis in technology decision-making.

## Contributing

Contributions are welcome, though we encourage you to first proliferate 10-15 alternative contribution strategies before committing to one.

## License

MIT License - Because choosing a license is another decision, and we've automated choosing the most permissive option.

## Acknowledgments

Built with decision fatigue, for decision fatigue, by those who've given up on making decisions.

---

*"The only winning move is not to choose."* - WarGames (modified)
