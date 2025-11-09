;; Reset Loop Breaker Contract
;; Manages password reset tokens and prevents infinite reset loops

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-token-expired (err u103))
(define-constant err-token-revoked (err u104))
(define-constant err-cooldown-active (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-unauthorized (err u107))

;; Token expiration time (30 days in blocks, ~144 blocks per day)
(define-constant token-expiration u4320)

;; Cooldown period between reset attempts (1 day in blocks)
(define-constant cooldown-period u144)

;; Maximum reset attempts before extended cooldown
(define-constant max-reset-attempts u5)

;; Data Variables
(define-data-var token-counter uint u0)
(define-data-var total-resets uint u0)

;; Data Maps

;; Store reset tokens with their metadata
(define-map reset-tokens
  { token-id: uint }
  {
    owner: principal,
    email-hash: (buff 32),
    created-at: uint,
    expires-at: uint,
    is-revoked: bool,
    used: bool
  }
)

;; Track reset attempts per user
(define-map user-reset-history
  { user: principal }
  {
    total-attempts: uint,
    last-reset-block: uint,
    consecutive-failures: uint,
    active-tokens: uint
  }
)

;; Map email hash to token ID for quick lookup
(define-map email-to-token
  { email-hash: (buff 32) }
  { token-id: uint }
)

;; Track active tokens per user
(define-map user-tokens
  { user: principal, token-id: uint }
  { active: bool }
)

;; Read-only functions

;; Get token details by token ID
(define-read-only (get-token (token-id uint))
  (map-get? reset-tokens { token-id: token-id })
)

;; Get user reset history
(define-read-only (get-user-history (user principal))
  (map-get? user-reset-history { user: user })
)

;; Check if user is in cooldown period
(define-read-only (is-in-cooldown (user principal))
  (let (
    (history (unwrap! (map-get? user-reset-history { user: user }) false))
    (last-reset (get last-reset-block history))
    (current-block stacks-block-height)
  )
    (< (- current-block last-reset) cooldown-period)
  )
)

;; Check if token is valid (exists, not expired, not revoked, not used)
(define-read-only (is-token-valid (token-id uint))
  (let (
    (token (unwrap! (map-get? reset-tokens { token-id: token-id }) false))
  )
    (and 
      (not (get is-revoked token))
      (not (get used token))
      (< stacks-block-height (get expires-at token))
    )
  )
)

;; Get token by email hash
(define-read-only (get-token-by-email (email-hash (buff 32)))
  (let (
    (token-map (map-get? email-to-token { email-hash: email-hash }))
  )
    (match token-map
      token-data (get-token (get token-id token-data))
      none
    )
  )
)

;; Get total number of resets system-wide
(define-read-only (get-total-resets)
  (var-get total-resets)
)

;; Get current token counter
(define-read-only (get-token-counter)
  (var-get token-counter)
)

;; Public functions

;; Create a new reset token
(define-public (create-reset-token (email-hash (buff 32)))
  (let (
    (token-id (+ (var-get token-counter) u1))
    (current-block stacks-block-height)
    (expires-at (+ current-block token-expiration))
    (user-history (default-to 
      { total-attempts: u0, last-reset-block: u0, consecutive-failures: u0, active-tokens: u0 }
      (map-get? user-reset-history { user: tx-sender })
    ))
  )
    ;; Check cooldown
    (asserts! (not (is-in-cooldown tx-sender)) err-cooldown-active)
    
    ;; Check if user has too many failed attempts
    (asserts! (< (get consecutive-failures user-history) max-reset-attempts) err-cooldown-active)
    
    ;; Create new token
    (map-set reset-tokens
      { token-id: token-id }
      {
        owner: tx-sender,
        email-hash: email-hash,
        created-at: current-block,
        expires-at: expires-at,
        is-revoked: false,
        used: false
      }
    )
    
    ;; Update email to token mapping
    (map-set email-to-token
      { email-hash: email-hash }
      { token-id: token-id }
    )
    
    ;; Mark token as active for user
    (map-set user-tokens
      { user: tx-sender, token-id: token-id }
      { active: true }
    )
    
    ;; Update user history
    (map-set user-reset-history
      { user: tx-sender }
      {
        total-attempts: (+ (get total-attempts user-history) u1),
        last-reset-block: current-block,
        consecutive-failures: (get consecutive-failures user-history),
        active-tokens: (+ (get active-tokens user-history) u1)
      }
    )
    
    ;; Increment counters
    (var-set token-counter token-id)
    (var-set total-resets (+ (var-get total-resets) u1))
    
    (ok token-id)
  )
)

;; Validate and use a reset token
(define-public (use-reset-token (token-id uint))
  (let (
    (token (unwrap! (map-get? reset-tokens { token-id: token-id }) err-not-found))
    (user-history (unwrap! (map-get? user-reset-history { user: tx-sender }) err-not-found))
  )
    ;; Verify token belongs to caller
    (asserts! (is-eq (get owner token) tx-sender) err-unauthorized)
    
    ;; Verify token is valid
    (asserts! (not (get is-revoked token)) err-token-revoked)
    (asserts! (not (get used token)) err-token-revoked)
    (asserts! (< stacks-block-height (get expires-at token)) err-token-expired)
    
    ;; Mark token as used
    (map-set reset-tokens
      { token-id: token-id }
      (merge token { used: true })
    )
    
    ;; Update user history - reset consecutive failures on success
    (map-set user-reset-history
      { user: tx-sender }
      (merge user-history { 
        consecutive-failures: u0,
        active-tokens: (- (get active-tokens user-history) u1)
      })
    )
    
    ;; Deactivate token for user
    (map-set user-tokens
      { user: tx-sender, token-id: token-id }
      { active: false }
    )
    
    (ok true)
  )
)

;; Revoke a reset token
(define-public (revoke-token (token-id uint))
  (let (
    (token (unwrap! (map-get? reset-tokens { token-id: token-id }) err-not-found))
    (user-history (unwrap! (map-get? user-reset-history { user: tx-sender }) err-not-found))
  )
    ;; Verify token belongs to caller
    (asserts! (is-eq (get owner token) tx-sender) err-unauthorized)
    
    ;; Verify token is not already revoked or used
    (asserts! (not (get is-revoked token)) err-token-revoked)
    (asserts! (not (get used token)) err-token-revoked)
    
    ;; Mark token as revoked
    (map-set reset-tokens
      { token-id: token-id }
      (merge token { is-revoked: true })
    )
    
    ;; Update user history
    (map-set user-reset-history
      { user: tx-sender }
      (merge user-history { 
        active-tokens: (- (get active-tokens user-history) u1)
      })
    )
    
    ;; Deactivate token for user
    (map-set user-tokens
      { user: tx-sender, token-id: token-id }
      { active: false }
    )
    
    (ok true)
  )
)

;; Report failed reset attempt (increases consecutive failures)
(define-public (report-failed-attempt)
  (let (
    (user-history (default-to 
      { total-attempts: u0, last-reset-block: u0, consecutive-failures: u0, active-tokens: u0 }
      (map-get? user-reset-history { user: tx-sender })
    ))
  )
    (map-set user-reset-history
      { user: tx-sender }
      (merge user-history { 
        consecutive-failures: (+ (get consecutive-failures user-history) u1)
      })
    )
    (ok true)
  )
)

;; title: reset-loop-breaker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

