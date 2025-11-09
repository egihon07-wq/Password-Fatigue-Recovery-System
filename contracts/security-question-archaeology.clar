;; Security Question Archaeology Contract
;; Securely stores and manages security question answers for account recovery

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-answer (err u204))
(define-constant err-max-questions-reached (err u205))
(define-constant err-question-locked (err u206))
(define-constant err-too-many-attempts (err u207))

;; Maximum number of questions per user
(define-constant max-questions-per-user u10)

;; Maximum verification attempts before lockout
(define-constant max-verification-attempts u3)

;; Lockout period in blocks (~1 hour = 6 blocks)
(define-constant lockout-period u6)

;; Data Variables
(define-data-var question-counter uint u0)
(define-data-var total-questions uint u0)
(define-data-var total-verifications uint u0)

;; Data Maps

;; Store security questions and hashed answers
(define-map security-questions
  { question-id: uint }
  {
    owner: principal,
    question-text: (string-ascii 256),
    answer-hash: (buff 32),
    created-at: uint,
    last-updated: uint,
    verification-count: uint,
    is-active: bool
  }
)

;; Track user's questions
(define-map user-questions
  { user: principal, index: uint }
  { question-id: uint }
)

;; Track number of questions per user
(define-map user-question-count
  { user: principal }
  { count: uint }
)

;; Track verification attempts and lockout status
(define-map verification-attempts
  { user: principal, question-id: uint }
  {
    attempts: uint,
    last-attempt-block: uint,
    is-locked: bool,
    locked-until: uint
  }
)

;; Store question categories for organization
(define-map question-categories
  { question-id: uint }
  { category: (string-ascii 64) }
)

;; Track successful verifications
(define-map verification-history
  { user: principal }
  {
    total-verifications: uint,
    last-verification: uint,
    successful-verifications: uint,
    failed-verifications: uint
  }
)

;; Read-only functions

;; Get question details by question ID
(define-read-only (get-question (question-id uint))
  (map-get? security-questions { question-id: question-id })
)

;; Get question by user and index
(define-read-only (get-user-question (user principal) (index uint))
  (let (
    (question-map (map-get? user-questions { user: user, index: index }))
  )
    (match question-map
      qdata (get-question (get question-id qdata))
      none
    )
  )
)

;; Get number of questions for a user
(define-read-only (get-user-question-count (user principal))
  (default-to 
    { count: u0 }
    (map-get? user-question-count { user: user })
  )
)

;; Check if question is locked due to too many attempts
(define-read-only (is-question-locked (user principal) (question-id uint))
  (let (
    (attempts-data (map-get? verification-attempts { user: user, question-id: question-id }))
  )
    (match attempts-data
      data (and 
        (get is-locked data)
        (< stacks-block-height (get locked-until data))
      )
      false
    )
  )
)

;; Get verification history for user
(define-read-only (get-verification-history (user principal))
  (map-get? verification-history { user: user })
)

;; Get total questions system-wide
(define-read-only (get-total-questions)
  (var-get total-questions)
)

;; Get total verifications system-wide
(define-read-only (get-total-verifications)
  (var-get total-verifications)
)

;; Get question category
(define-read-only (get-question-category (question-id uint))
  (map-get? question-categories { question-id: question-id })
)

;; Check if user can add more questions
(define-read-only (can-add-question (user principal))
  (let (
    (count-data (get-user-question-count user))
  )
    (< (get count count-data) max-questions-per-user)
  )
)

;; Public functions

;; Store a new security question with hashed answer
(define-public (store-question (question-text (string-ascii 256)) (answer-hash (buff 32)) (category (string-ascii 64)))
  (let (
    (question-id (+ (var-get question-counter) u1))
    (current-block stacks-block-height)
    (count-data (get-user-question-count tx-sender))
    (current-count (get count count-data))
  )
    ;; Check if user can add more questions
    (asserts! (< current-count max-questions-per-user) err-max-questions-reached)
    
    ;; Create new question
    (map-set security-questions
      { question-id: question-id }
      {
        owner: tx-sender,
        question-text: question-text,
        answer-hash: answer-hash,
        created-at: current-block,
        last-updated: current-block,
        verification-count: u0,
        is-active: true
      }
    )
    
    ;; Set question category
    (map-set question-categories
      { question-id: question-id }
      { category: category }
    )
    
    ;; Add to user's question list
    (map-set user-questions
      { user: tx-sender, index: current-count }
      { question-id: question-id }
    )
    
    ;; Update user question count
    (map-set user-question-count
      { user: tx-sender }
      { count: (+ current-count u1) }
    )
    
    ;; Initialize verification attempts
    (map-set verification-attempts
      { user: tx-sender, question-id: question-id }
      {
        attempts: u0,
        last-attempt-block: u0,
        is-locked: false,
        locked-until: u0
      }
    )
    
    ;; Increment counters
    (var-set question-counter question-id)
    (var-set total-questions (+ (var-get total-questions) u1))
    
    (ok question-id)
  )
)

;; Verify an answer to a security question
(define-public (verify-answer (question-id uint) (answer-hash (buff 32)))
  (let (
    (question (unwrap! (map-get? security-questions { question-id: question-id }) err-not-found))
    (attempts-data (default-to
      { attempts: u0, last-attempt-block: u0, is-locked: false, locked-until: u0 }
      (map-get? verification-attempts { user: tx-sender, question-id: question-id })
    ))
    (history (default-to
      { total-verifications: u0, last-verification: u0, successful-verifications: u0, failed-verifications: u0 }
      (map-get? verification-history { user: tx-sender })
    ))
  )
    ;; Check if question belongs to user
    (asserts! (is-eq (get owner question) tx-sender) err-unauthorized)
    
    ;; Check if question is active
    (asserts! (get is-active question) err-not-found)
    
    ;; Check if question is locked
    (asserts! (not (is-question-locked tx-sender question-id)) err-question-locked)
    
    ;; Check if answer matches
    (if (is-eq (get answer-hash question) answer-hash)
      (begin
        ;; Correct answer - reset attempts and update success count
        (map-set verification-attempts
          { user: tx-sender, question-id: question-id }
          {
            attempts: u0,
            last-attempt-block: stacks-block-height,
            is-locked: false,
            locked-until: u0
          }
        )
        
        ;; Update verification history
        (map-set verification-history
          { user: tx-sender }
          {
            total-verifications: (+ (get total-verifications history) u1),
            last-verification: stacks-block-height,
            successful-verifications: (+ (get successful-verifications history) u1),
            failed-verifications: (get failed-verifications history)
          }
        )
        
        ;; Update question verification count
        (map-set security-questions
          { question-id: question-id }
          (merge question { verification-count: (+ (get verification-count question) u1) })
        )
        
        ;; Increment total verifications
        (var-set total-verifications (+ (var-get total-verifications) u1))
        
        (ok true)
      )
      (begin
        ;; Wrong answer - increment attempts
        (let (
          (new-attempts (+ (get attempts attempts-data) u1))
          (should-lock (>= new-attempts max-verification-attempts))
        )
          (map-set verification-attempts
            { user: tx-sender, question-id: question-id }
            {
              attempts: new-attempts,
              last-attempt-block: stacks-block-height,
              is-locked: should-lock,
              locked-until: (if should-lock (+ stacks-block-height lockout-period) u0)
            }
          )
          
          ;; Update verification history
          (map-set verification-history
            { user: tx-sender }
            {
              total-verifications: (+ (get total-verifications history) u1),
              last-verification: stacks-block-height,
              successful-verifications: (get successful-verifications history),
              failed-verifications: (+ (get failed-verifications history) u1)
            }
          )
          
          (if should-lock
            err-too-many-attempts
            err-invalid-answer
          )
        )
      )
    )
  )
)

;; Update an existing security question
(define-public (update-question (question-id uint) (new-question-text (string-ascii 256)) (new-answer-hash (buff 32)))
  (let (
    (question (unwrap! (map-get? security-questions { question-id: question-id }) err-not-found))
  )
    ;; Verify ownership
    (asserts! (is-eq (get owner question) tx-sender) err-unauthorized)
    
    ;; Check if question is active
    (asserts! (get is-active question) err-not-found)
    
    ;; Update question
    (map-set security-questions
      { question-id: question-id }
      (merge question {
        question-text: new-question-text,
        answer-hash: new-answer-hash,
        last-updated: stacks-block-height
      })
    )
    
    ;; Reset verification attempts
    (map-set verification-attempts
      { user: tx-sender, question-id: question-id }
      {
        attempts: u0,
        last-attempt-block: u0,
        is-locked: false,
        locked-until: u0
      }
    )
    
    (ok true)
  )
)

;; Deactivate a security question
(define-public (deactivate-question (question-id uint))
  (let (
    (question (unwrap! (map-get? security-questions { question-id: question-id }) err-not-found))
  )
    ;; Verify ownership
    (asserts! (is-eq (get owner question) tx-sender) err-unauthorized)
    
    ;; Deactivate question
    (map-set security-questions
      { question-id: question-id }
      (merge question { is-active: false })
    )
    
    (ok true)
  )
)

;; Unlock a locked question (can only be done by owner after lockout period)
(define-public (unlock-question (question-id uint))
  (let (
    (question (unwrap! (map-get? security-questions { question-id: question-id }) err-not-found))
    (attempts-data (unwrap! (map-get? verification-attempts { user: tx-sender, question-id: question-id }) err-not-found))
  )
    ;; Verify ownership
    (asserts! (is-eq (get owner question) tx-sender) err-unauthorized)
    
    ;; Check if lockout period has passed
    (asserts! (>= stacks-block-height (get locked-until attempts-data)) err-question-locked)
    
    ;; Unlock and reset attempts
    (map-set verification-attempts
      { user: tx-sender, question-id: question-id }
      {
        attempts: u0,
        last-attempt-block: stacks-block-height,
        is-locked: false,
        locked-until: u0
      }
    )
    
    (ok true)
  )
)
