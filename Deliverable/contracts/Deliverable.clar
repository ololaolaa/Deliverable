;; Deliverable Smart Contract
;; A contract for managing project deliverables with milestone tracking and payments

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATUS (err u102))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_DEADLINE (err u105))

;; Data Variables
(define-data-var deliverable-counter uint u0)

;; Status enum values
(define-constant STATUS_CREATED u0)
(define-constant STATUS_ASSIGNED u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_APPROVED u4)
(define-constant STATUS_REJECTED u5)

;; Maps
(define-map deliverables 
  uint 
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    client: principal,
    contractor: (optional principal),
    payment-amount: uint,
    deadline: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map deliverable-submissions
  uint
  {
    submission-hash: (string-ascii 64),
    submitted-at: uint,
    notes: (string-ascii 300)
  }
)

(define-map user-deliverables principal (list 100 uint))

;; Private Functions
(define-private (is-valid-status (status uint))
  (or 
    (is-eq status STATUS_CREATED)
    (is-eq status STATUS_ASSIGNED)
    (is-eq status STATUS_IN_PROGRESS)
    (is-eq status STATUS_COMPLETED)
    (is-eq status STATUS_APPROVED)
    (is-eq status STATUS_REJECTED)
  )
)

(define-private (add-to-user-deliverables (user principal) (deliverable-id uint))
  (let ((current-list (default-to (list) (map-get? user-deliverables user))))
    (map-set user-deliverables user (unwrap-panic (as-max-len? (append current-list deliverable-id) u100)))
  )
)

;; Read-only Functions
(define-read-only (get-deliverable (deliverable-id uint))
  (map-get? deliverables deliverable-id)
)

(define-read-only (get-deliverable-submission (deliverable-id uint))
  (map-get? deliverable-submissions deliverable-id)
)

(define-read-only (get-user-deliverables (user principal))
  (default-to (list) (map-get? user-deliverables user))
)

(define-read-only (get-deliverable-count)
  (var-get deliverable-counter)
)

(define-read-only (get-status-name (status uint))
  (if (is-eq status STATUS_CREATED) "CREATED"
  (if (is-eq status STATUS_ASSIGNED) "ASSIGNED"
  (if (is-eq status STATUS_IN_PROGRESS) "IN_PROGRESS"
  (if (is-eq status STATUS_COMPLETED) "COMPLETED"
  (if (is-eq status STATUS_APPROVED) "APPROVED"
  (if (is-eq status STATUS_REJECTED) "REJECTED"
  "UNKNOWN"))))))
)

;; Public Functions

;; Create a new deliverable
(define-public (create-deliverable 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (payment-amount uint)
  (deadline uint)
)
  (let ((deliverable-id (+ (var-get deliverable-counter) u1)))
    (begin
      (asserts! (> deadline stacks-block-height) ERR_INVALID_DEADLINE)
      (asserts! (> payment-amount u0) ERR_INSUFFICIENT_PAYMENT)
      
      (map-set deliverables deliverable-id {
        title: title,
        description: description,
        client: tx-sender,
        contractor: none,
        payment-amount: payment-amount,
        deadline: deadline,
        status: STATUS_CREATED,
        created-at: stacks-block-height,
        completed-at: none
      })
      
      (add-to-user-deliverables tx-sender deliverable-id)
      (var-set deliverable-counter deliverable-id)
      (ok deliverable-id)
    )
  )
)

;; Assign deliverable to a contractor
(define-public (assign-deliverable (deliverable-id uint) (contractor principal))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (get client deliverable) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_CREATED) ERR_INVALID_STATUS)
      
      (map-set deliverables deliverable-id 
        (merge deliverable {
          contractor: (some contractor),
          status: STATUS_ASSIGNED
        })
      )
      
      (add-to-user-deliverables contractor deliverable-id)
      (ok true)
    )
  )
)

;; Start work on deliverable (contractor only)
(define-public (start-work (deliverable-id uint))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (some tx-sender) (get contractor deliverable)) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_ASSIGNED) ERR_INVALID_STATUS)
      
      (map-set deliverables deliverable-id 
        (merge deliverable {
          status: STATUS_IN_PROGRESS
        })
      )
      
      (ok true)
    )
  )
)

;; Submit completed deliverable
(define-public (submit-deliverable 
  (deliverable-id uint)
  (submission-hash (string-ascii 64))
  (notes (string-ascii 300))
)
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (some tx-sender) (get contractor deliverable)) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
      
      (map-set deliverables deliverable-id 
        (merge deliverable {
          status: STATUS_COMPLETED,
          completed-at: (some stacks-block-height)
        })
      )
      
      (map-set deliverable-submissions deliverable-id {
        submission-hash: submission-hash,
        submitted-at: stacks-block-height,
        notes: notes
      })
      
      (ok true)
    )
  )
)

;; Approve deliverable and release payment
(define-public (approve-deliverable (deliverable-id uint))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (get client deliverable) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_COMPLETED) ERR_INVALID_STATUS)
      
      (map-set deliverables deliverable-id 
        (merge deliverable {
          status: STATUS_APPROVED
        })
      )
      
      ;; Transfer payment to contractor
      (try! (stx-transfer? 
        (get payment-amount deliverable)
        tx-sender
        (unwrap-panic (get contractor deliverable))
      ))
      
      (ok true)
    )
  )
)

;; Reject deliverable
(define-public (reject-deliverable (deliverable-id uint) (reason (string-ascii 200)))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (get client deliverable) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_COMPLETED) ERR_INVALID_STATUS)
      
      (map-set deliverables deliverable-id 
        (merge deliverable {
          status: STATUS_REJECTED
        })
      )
      
      (ok true)
    )
  )
)

;; Cancel deliverable (only if not started or assigned)
(define-public (cancel-deliverable (deliverable-id uint))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (get client deliverable) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (or 
        (is-eq (get status deliverable) STATUS_CREATED)
        (is-eq (get status deliverable) STATUS_ASSIGNED)
      ) ERR_INVALID_STATUS)
      
      (map-delete deliverables deliverable-id)
      (ok true)
    )
  )
)

;; Deposit payment for deliverable (escrow)
(define-public (deposit-payment (deliverable-id uint))
  (let ((deliverable (unwrap! (map-get? deliverables deliverable-id) ERR_NOT_FOUND)))
    (begin
      (asserts! (is-eq (get client deliverable) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status deliverable) STATUS_ASSIGNED) ERR_INVALID_STATUS)
      
      ;; Transfer STX to contract for escrow
      (try! (stx-transfer? 
        (get payment-amount deliverable)
        tx-sender
        (as-contract tx-sender)
      ))
      
      (ok true)
    )
  )
)