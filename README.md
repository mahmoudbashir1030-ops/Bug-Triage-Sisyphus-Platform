# Bug Triage Sisyphus Platform

A blockchain-based bug triage system that embraces the eternal struggle of backlog management with heroic futility. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Bug Triage Sisyphus Platform is a decentralized system designed to manage bug reports with a philosophical twist on traditional triage workflows. Like Sisyphus eternally pushing his boulder, this platform acknowledges the cyclical nature of bug management where priority bugs have a tendency to resurface with heroic regularity.

## System Architecture

The platform consists of two core smart contracts that work together to provide a robust bug triage system:

### 1. Duplicate Detector Doppelgänger
This contract manages bug detection and ensures that duplicates are subtly distinguished from true duplicates. It provides sophisticated fingerprinting mechanisms to identify similar bugs while maintaining their unique characteristics.

**Key Features:**
- Bug fingerprint generation and storage
- Similarity scoring between bug reports
- Duplicate relationship mapping
- Threshold-based duplicate detection
- Historical tracking of bug patterns

### 2. Priority 2.5 Calibrator
This contract introduces the revolutionary concept of half-priorities, creating nuanced priority levels that feel actionable while embracing the ambiguity of real-world bug triage.

**Key Features:**
- Fractional priority assignment (supporting .5 increments)
- Dynamic priority recalibration
- Priority drift tracking over time
- Automated priority suggestions
- Historical priority audit trail

## Technical Stack

- **Blockchain**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarity SDK

## Core Concepts

### Bug Fingerprinting
Each bug receives a unique fingerprint based on multiple characteristics, allowing the system to identify patterns while respecting the individuality of each report.

### Priority Calibration
The platform supports standard priorities (1, 2, 3, 4, 5) as well as intermediate priorities (1.5, 2.5, 3.5, 4.5) to capture the subtle gradations of urgency that exist in real-world triage scenarios.

### Heroic Futility
The system acknowledges that some bugs will perpetually rise in priority, cycling through the backlog with Sisyphean determination. This is tracked and embraced as a feature, not a bug.

## Smart Contract Details

### Duplicate Detector Doppelgänger Contract
- Stores bug fingerprints as structured data
- Calculates similarity scores between bugs
- Maintains relationships between potential duplicates
- Provides query functions for duplicate detection

### Priority 2.5 Calibrator Contract
- Manages priority assignments with decimal precision
- Tracks priority changes over time
- Calculates priority drift metrics
- Suggests optimal priority levels based on historical patterns

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Bug-Triage-Sisyphus-Platform
npm install
```

### Running Tests

```bash
clarinet test
```

### Contract Verification

```bash
clarinet check
```

### Deployment

Deploy to Stacks testnet:
```bash
clarinet deploy --testnet
```

Deploy to Stacks mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Registering a Bug
Submit a new bug with fingerprint data to the Duplicate Detector contract, which will automatically check for similar existing bugs.

### Assigning Priority
Use the Priority Calibrator to assign a precise priority level, including fractional priorities for those edge cases that don't fit traditional categories.

### Tracking Priority Evolution
Monitor how bug priorities change over time, identifying patterns of priority inflation or deflation.

## Philosophy

This platform embraces several key principles:

1. **Acknowledgment of Reality**: Bug backlogs are eternal; some bugs will perpetually resurface
2. **Precision in Ambiguity**: Half-priorities provide actionable clarity in uncertain situations  
3. **Pattern Recognition**: True duplicates and near-duplicates both deserve attention
4. **Historical Awareness**: Understanding past patterns helps inform future decisions
5. **Heroic Persistence**: Like Sisyphus, we push forward knowing the work is never truly done

## Contributing

Contributions are welcome! Please ensure all smart contract changes pass `clarinet check` and include appropriate tests.

## License

MIT License

## Acknowledgments

Inspired by the eternal struggle of bug triage teams everywhere, and the philosophical musings of Albert Camus on the absurd hero.

---

*"One must imagine the bug triager happy."*
