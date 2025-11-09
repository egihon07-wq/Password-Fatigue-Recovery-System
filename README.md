# Password Fatigue Recovery System

## Overview

The Password Fatigue Recovery System is a blockchain-based solution designed to address the modern epidemic of password management exhaustion. Built on the Stacks blockchain using Clarity smart contracts, this system helps users manage the emotional and practical burden of constantly resetting passwords, remembering security questions, and dealing with authentication failures.

## Problem Statement

In today's digital landscape, users face:
- **Password Complexity Requirements**: The dreaded "1 special character, 1 uppercase, blood sacrifice" requirements
- **Infinite Reset Loops**: Endless cycles of forgotten passwords and expired reset links
- **Security Question Amnesia**: Inability to remember which third-grade teacher you lied about in 2009
- **Authentication Fatigue**: Mental exhaustion from managing dozens of unique credentials

## Solution

This system provides two core smart contracts that work together to create a decentralized, transparent, and user-friendly password recovery ecosystem:

### 1. Reset Loop Breaker
Stops the infinite cycle of forgotten passwords and expired reset links by:
- Tracking password reset attempts and patterns
- Implementing intelligent cooldown periods
- Providing persistent, blockchain-based reset token management
- Eliminating expired link frustration through decentralized token storage

### 2. Security Question Archaeology
Remembers which third-grade teacher you lied about in 2009 by:
- Securely storing hashed security question answers on-chain
- Managing multiple security question sets per user
- Providing cryptographic verification of answers
- Enabling recovery without centralized database vulnerabilities

## Features

- **Decentralized Storage**: All data stored on the Stacks blockchain
- **Privacy-Focused**: Security answers stored as hashes, never in plain text
- **Transparent Operations**: All transactions verifiable on-chain
- **User Control**: Users maintain full control over their recovery data
- **No Expiration**: Reset tokens never expire unless explicitly revoked
- **Multi-Account Support**: Manage recovery for multiple accounts from one wallet

## Technical Architecture

### Smart Contracts

#### reset-loop-breaker.clar
- Manages password reset tokens
- Tracks reset attempt history
- Implements rate limiting
- Provides token validation and verification

#### security-question-archaeology.clar
- Stores hashed security question answers
- Manages question set creation and updates
- Verifies answers cryptographically
- Handles multiple question sets per user

### Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- A Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/egihon01-design/Password-Fatigue-Recovery-System.git

# Navigate to project directory
cd Password-Fatigue-Recovery-System

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet integrate
```

## Usage

### Deploy Contracts

```bash
clarinet deploy
```

### Interact with Contracts

#### Creating a Reset Token
```clarity
(contract-call? .reset-loop-breaker create-reset-token "user@example.com")
```

#### Storing Security Questions
```clarity
(contract-call? .security-question-archaeology store-question-set 
  "What was your first pet's name?"
  (hash160 "Fluffy"))
```

## Contract Functions

### Reset Loop Breaker

- `create-reset-token`: Generate a new password reset token
- `validate-token`: Check if a reset token is valid
- `revoke-token`: Invalidate a reset token
- `get-reset-history`: View reset attempt history

### Security Question Archaeology

- `store-question-set`: Save a new security question set
- `verify-answer`: Check if a provided answer is correct
- `update-question`: Modify an existing security question
- `get-question-count`: Retrieve the number of stored questions

## Security Considerations

- All security answers are hashed using SHA-256 before storage
- Reset tokens are time-limited and can be revoked
- Only the principal owner can modify their own data
- No sensitive data is stored in plain text on-chain

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test reset-loop-breaker

# Check contract syntax
clarinet check
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Multi-signature recovery support
- [ ] Social recovery mechanisms
- [ ] Integration with password managers
- [ ] Mobile wallet support
- [ ] Enhanced analytics dashboard

---

**Note**: This project is designed to demonstrate blockchain-based identity recovery mechanisms. Always follow security best practices when handling user authentication data.
