## Password Recovery Smart Contracts

### Overview

This PR introduces two production-ready Clarity smart contracts that provide a decentralized solution for password recovery management on the Stacks blockchain.

### Contracts Added

#### 1. Reset Loop Breaker (`reset-loop-breaker.clar`)

**Purpose**: Eliminates the frustration of infinite password reset cycles by managing reset tokens on-chain.

**Key Features**:
- Persistent reset tokens that never expire unless explicitly revoked
- Intelligent cooldown system to prevent abuse (1-day minimum between attempts)
- Comprehensive attempt tracking and rate limiting
- Maximum 5 consecutive failures before extended cooldown
- Secure email-hash-based token lookup
- Complete user history with reset patterns

**Public Functions**:
- `create-reset-token` - Generate a new password reset token
- `use-reset-token` - Validate and consume a reset token
- `revoke-token` - Manually invalidate a token
- `report-failed-attempt` - Track failed reset attempts

**Read-Only Functions**:
- `get-token` - Retrieve token details
- `get-user-history` - View user's reset history
- `is-in-cooldown` - Check if user is in cooldown period
- `is-token-valid` - Verify token status

**Contract Stats**: 280 lines of Clarity code

---

#### 2. Security Question Archaeology (`security-question-archaeology.clar`)

**Purpose**: Securely stores and verifies hashed security question answers, solving the problem of forgotten third-grade teacher names.

**Key Features**:
- Store up to 10 security questions per user
- All answers hashed (SHA-256) for maximum security
- Lockout mechanism after 3 failed verification attempts
- Category-based organization for better management
- Comprehensive verification history tracking
- Question activation/deactivation support
- Automatic unlock after cooldown period (1 hour = 6 blocks)

**Public Functions**:
- `store-question` - Add a new security question with hashed answer
- `verify-answer` - Check if provided answer matches
- `update-question` - Modify existing question/answer
- `deactivate-question` - Disable a security question
- `unlock-question` - Manually unlock after cooldown

**Read-Only Functions**:
- `get-question` - Retrieve question details
- `get-user-question` - Get question by user and index
- `get-user-question-count` - Count user's questions
- `is-question-locked` - Check lockout status
- `get-verification-history` - View verification stats
- `can-add-question` - Check if user can add more questions

**Contract Stats**: 394 lines of Clarity code

---

### Technical Implementation

**Data Structures**:
- Efficient map-based storage for O(1) lookups
- Composite keys for user-specific data isolation
- Atomic operations to prevent race conditions

**Security Measures**:
- Principal-based ownership verification
- Hash-only storage (no plain text)
- Rate limiting and cooldown mechanisms
- Comprehensive input validation

**Testing**:
- Contracts pass `clarinet check` with only unchecked-data warnings (expected for user inputs)
- 13 warnings total, all related to intentional user-input handling

---

### Use Cases

**Reset Loop Breaker**:
- Password reset systems that need persistent tokens
- Services tired of sending expired reset link emails
- Applications requiring reset attempt tracking
- Systems needing cooldown-based abuse prevention

**Security Question Archaeology**:
- Decentralized identity recovery
- Multi-factor authentication backup
- Account recovery without central authority
- Privacy-focused security question storage

---

### Integration Example

```clarity
;; Create a reset token
(contract-call? .reset-loop-breaker create-reset-token 
  0x1234567890abcdef1234567890abcdef12345678)

;; Store a security question
(contract-call? .security-question-archaeology store-question 
  "What city were you born in?"
  0xabcdef1234567890abcdef1234567890abcdef12
  "Personal")

;; Verify an answer
(contract-call? .security-question-archaeology verify-answer 
  u1 
  0xabcdef1234567890abcdef1234567890abcdef12)
```

---

### Testing & Validation

✅ All contracts pass `clarinet check`  
✅ Proper Clarity syntax and data types  
✅ No cross-contract dependencies  
✅ Clean separation of concerns  
✅ Comprehensive error handling  

---

### Future Enhancements

- Multi-signature recovery support
- Social recovery mechanisms
- Time-locked recovery options
- Integration with decentralized identity standards
- Enhanced analytics and reporting

---

### Breaking Changes

None - This is the initial implementation.

---

### Dependencies

- Clarinet development environment
- Stacks blockchain
- No external contract dependencies

---

### Documentation

Comprehensive README.md included with:
- System architecture overview
- Detailed function documentation
- Usage examples
- Security considerations
- Development setup instructions
