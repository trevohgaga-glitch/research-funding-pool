## Overview

This smart contract system allows qualified academics to participate in a democratic funding allocation process. Researchers submit proposals requesting funding for open-source research projects, while registered academics vote to approve or reject these proposals. Once approved, funds are automatically distributed from a community pool.

## Core Features

### Academic Registration
- Academics register to become eligible voters
- Reputation system tracks voting participation
- Registry maintains verified academic status

### Proposal Submission
- Researchers submit detailed funding proposals
- Each proposal includes title, description, funding amount, and duration
- Proposals enter a voting phase upon submission

### Democratic Voting
- Registered academics cast votes on active proposals
- One vote per academic per proposal
- Voting period with configurable duration
- Proposals require minimum approval threshold

### Fund Management
- Community pool receives contributions
- Automatic fund distribution upon proposal approval
- Milestone-based fund release mechanism
- Transparent tracking of all fund movements

### Milestone Tracking
- Approved proposals can report research milestones
- Progress tracking for funded research
- Accountability mechanism for fund utilization

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain, ensuring:
- Transparent governance
- Immutable voting records
- Secure fund custody
- Automated distribution logic

## Use Cases

- Open-source academic research
- Cross-institutional collaboration
- Transparent grant distribution
- Community-driven research priorities
- Early-stage research funding

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
clarinet test
```

### Contract Deployment
Deploy the contract to Stacks blockchain using Clarinet deployment plans.

## Contract Functions

### Public Functions
- `register-academic`: Register as a voting academic
- `submit-proposal`: Submit research funding proposal
- `vote-on-proposal`: Cast vote on active proposal
- `contribute-to-pool`: Add funds to the community pool
- `claim-funds`: Approved proposer claims allocated funds
- `report-milestone`: Submit progress milestone

### Read-Only Functions
- `get-proposal`: Retrieve proposal details
- `get-academic`: Get academic voter information
- `get-pool-balance`: Check available pool funds
- `get-vote`: Check specific vote record
- `is-proposal-approved`: Check proposal approval status

## Governance Parameters

- Minimum vote threshold for approval
- Voting period duration
- Maximum funding amount per proposal
- Academic reputation requirements

## Security Considerations

- Only registered academics can vote
- Proposals cannot be modified after submission
- Double-voting prevention
- Fund claiming restricted to approved proposals
- Time-based voting periods

## License

MIT License - Open source for academic and research use
