;; Batchly - Pharmaceutical Batch Tracking Smart Contract
;; Track medicine batches through their lifecycle with custody and quality monitoring

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-phase (err u103))
(define-constant err-already-exists (err u104))

;; Define batch phases
(define-constant phase-manufactured u0)
(define-constant phase-quality-checked u1)
(define-constant phase-in-distribution u2)
(define-constant phase-dispensed u3)
(define-constant phase-recalled u4)

;; Define data structures
(define-map batches
  { batch-id: uint }
  {
    custodian: principal,
    producer: principal,
    current-facility: (string-ascii 100),
    target-facility: (string-ascii 100),
    phase: uint,
    manufactured-at: uint,
    last-checked: uint,
    medication-name: (string-ascii 200),
    quantity: uint,
    expiry-value: uint
  }
)

(define-map custody-chain
  { batch-id: uint, checkpoint: uint }
  {
    activity: (string-ascii 50),
    handler: principal,
    timestamp: uint,
    facility: (string-ascii 100),
    remarks: (string-ascii 200)
  }
)

(define-data-var next-batch-id uint u1)
(define-data-var total-batches uint u0)

;; Read-only functions
(define-read-only (get-batch (batch-id uint))
  (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-custody-record (batch-id uint) (checkpoint uint))
  (map-get? custody-chain { batch-id: batch-id, checkpoint: checkpoint })
)

(define-read-only (get-total-batches)
  (var-get total-batches)
)

(define-read-only (get-next-batch-id)
  (var-get next-batch-id)
)

(define-read-only (is-valid-phase (phase uint))
  (or
    (is-eq phase phase-manufactured)
    (or
      (is-eq phase phase-quality-checked)
      (or
        (is-eq phase phase-in-distribution)
        (or
          (is-eq phase phase-dispensed)
          (is-eq phase phase-recalled)
        )
      )
    )
  )
)

;; Public functions
(define-public (manufacture-batch 
  (medication-name (string-ascii 200))
  (target-facility (string-ascii 100))
  (current-facility (string-ascii 100))
  (quantity uint)
  (expiry-value uint))
  (let 
    (
      (batch-id (var-get next-batch-id))
      (current-time stacks-block-height)
    )
    (asserts! (> (len medication-name) u0) err-not-found)
    (asserts! (> (len target-facility) u0) err-not-found)
    (asserts! (> quantity u0) err-not-found)
    
    ;; Manufacture the batch
    (map-set batches
      { batch-id: batch-id }
      {
        custodian: tx-sender,
        producer: tx-sender,
        current-facility: current-facility,
        target-facility: target-facility,
        phase: phase-manufactured,
        manufactured-at: current-time,
        last-checked: current-time,
        medication-name: medication-name,
        quantity: quantity,
        expiry-value: expiry-value
      }
    )
    
    ;; Add to custody chain
    (map-set custody-chain
      { batch-id: batch-id, checkpoint: u0 }
      {
        activity: "MANUFACTURED",
        handler: tx-sender,
        timestamp: current-time,
        facility: current-facility,
        remarks: "Batch manufactured"
      }
    )
    
    ;; Update counters
    (var-set next-batch-id (+ batch-id u1))
    (var-set total-batches (+ (var-get total-batches) u1))
    
    (ok batch-id)
  )
)

(define-public (update-batch-phase 
  (batch-id uint)
  (new-phase uint)
  (new-facility (string-ascii 100))
  (remarks (string-ascii 200)))
  (let 
    (
      (batch-data (unwrap! (map-get? batches { batch-id: batch-id }) err-not-found))
      (current-time stacks-block-height)
      (custody-checkpoint (get-custody-checkpoint batch-id))
    )
    (asserts! (is-valid-phase new-phase) err-invalid-phase)
    (asserts! (is-eq (get custodian batch-data) tx-sender) err-unauthorized)
    
    ;; Update batch
    (map-set batches
      { batch-id: batch-id }
      (merge batch-data {
        phase: new-phase,
        current-facility: new-facility,
        last-checked: current-time
      })
    )
    
    ;; Add to custody chain
    (map-set custody-chain
      { batch-id: batch-id, checkpoint: custody-checkpoint }
      {
        activity: (phase-to-string new-phase),
        handler: tx-sender,
        timestamp: current-time,
        facility: new-facility,
        remarks: remarks
      }
    )
    
    (ok true)
  )
)

(define-public (transfer-batch (batch-id uint) (new-custodian principal))
  (let 
    (
      (batch-data (unwrap! (map-get? batches { batch-id: batch-id }) err-not-found))
      (current-time stacks-block-height)
      (custody-checkpoint (get-custody-checkpoint batch-id))
    )
    (asserts! (is-eq (get custodian batch-data) tx-sender) err-unauthorized)
    
    ;; Transfer custody
    (map-set batches
      { batch-id: batch-id }
      (merge batch-data {
        custodian: new-custodian,
        last-checked: current-time
      })
    )
    
    ;; Add to custody chain
    (map-set custody-chain
      { batch-id: batch-id, checkpoint: custody-checkpoint }
      {
        activity: "TRANSFERRED",
        handler: tx-sender,
        timestamp: current-time,
        facility: (get current-facility batch-data),
        remarks: "Custody transferred"
      }
    )
    
    (ok true)
  )
)

(define-public (recall-batch (batch-id uint) (recall-remarks (string-ascii 200)))
  (let 
    (
      (batch-data (unwrap! (map-get? batches { batch-id: batch-id }) err-not-found))
      (current-time stacks-block-height)
      (custody-checkpoint (get-custody-checkpoint batch-id))
    )
    (asserts! (is-eq (get custodian batch-data) tx-sender) err-unauthorized)
    
    ;; Mark as recalled
    (map-set batches
      { batch-id: batch-id }
      (merge batch-data {
        phase: phase-recalled,
        last-checked: current-time
      })
    )
    
    ;; Add to custody chain
    (map-set custody-chain
      { batch-id: batch-id, checkpoint: custody-checkpoint }
      {
        activity: "RECALLED",
        handler: tx-sender,
        timestamp: current-time,
        facility: (get current-facility batch-data),
        remarks: recall-remarks
      }
    )
    
    (ok true)
  )
)

;; Private functions
(define-private (get-custody-checkpoint (batch-id uint))
  (let ((checkpoint u0))
    (+ checkpoint u1)
  )
)

(define-private (phase-to-string (phase uint))
  (if (is-eq phase phase-manufactured)
    "MANUFACTURED"
    (if (is-eq phase phase-quality-checked)
      "QUALITY_CHECKED"
      (if (is-eq phase phase-in-distribution)
        "IN_DISTRIBUTION"
        (if (is-eq phase phase-dispensed)
          "DISPENSED"
          "RECALLED"
        )
      )
    )
  )
)

;; Initialize contract
(begin
  (var-set next-batch-id u1)
  (var-set total-batches u0)
)