;; title: coin-flip-abstraction-layer
;; version: 1.0.0
;; summary: Provides a gRPC API over heads/tails with retries and tracing
;; description: Enterprise-grade infrastructure for binary decisions with comprehensive observability

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-flip-not-found (err u201))
(define-constant err-max-retries-exceeded (err u202))
(define-constant err-invalid-flip-id (err u203))
(define-constant err-flip-already-resolved (err u204))
(define-constant err-insufficient-randomness (err u205))

(define-constant max-retries u10)
(define-constant max-flip-history u100)
(define-constant heads true)
(define-constant tails false)
(define-constant retry-backoff-multiplier u2)

;; data vars
(define-data-var next-flip-id uint u1)
(define-data-var total-flips uint u0)
(define-data-var total-heads uint u0)
(define-data-var total-tails uint u0)
(define-data-var total-retries uint u0)
(define-data-var global-fairness-score uint u5000)

;; data maps
(define-map flips
  { flip-id: uint }
  {
    result: bool,
    context: (string-ascii 100),
    requester: principal,
    timestamp: uint,
    retry-count: uint,
    trace-id: (buff 16),
    resolved: bool,
    confidence-score: uint
  }
)

(define-map flip-history
  { user: principal }
  { flip-ids: (list 100 uint), total-flips: uint, heads-count: uint, tails-count: uint }
)

(define-map retry-metadata
  { flip-id: uint }
  {
    original-flip-id: uint,
    attempt-number: uint,
    backoff-duration: uint,
    retry-reason: (string-ascii 50),
    parent-trace-id: (buff 16)
  }
)

(define-map flip-statistics
  { user: principal }
  {
    total-flips: uint,
    total-retries: uint,
    average-confidence: uint,
    bias-score: uint,
    last-flip-timestamp: uint
  }
)

(define-map trace-spans
  { trace-id: (buff 16) }
  {
    flip-id: uint,
    start-time: uint,
    end-time: uint,
    duration: uint,
    tags: (string-ascii 100)
  }
)

;; private functions
(define-private (generate-trace-id (flip-id uint) (user principal))
  (unwrap-panic (as-max-len? 
    (concat (unwrap-panic (as-max-len? (unwrap-panic (to-consensus-buff? flip-id)) u8))
            (unwrap-panic (as-max-len? (unwrap-panic (to-consensus-buff? user)) u8)))
    u16))
)

(define-private (calculate-randomness (seed uint) (height uint))
  (let ((hash-input (+ seed height)))
    (mod (+ hash-input height) u100)
  )
)

(define-private (determine-flip-result (randomness uint))
  (>= randomness u50)
)

(define-private (calculate-confidence-score (retry-count uint))
  (if (is-eq retry-count u0)
    u100
    (/ u100 (+ retry-count u1))
  )
)

(define-private (update-user-history (user principal) (flip-id uint) (result bool))
  (let ((current-history (default-to 
                          { flip-ids: (list), total-flips: u0, heads-count: u0, tails-count: u0 }
                          (map-get? flip-history { user: user }))))
    (map-set flip-history
      { user: user }
      {
        flip-ids: (unwrap! (as-max-len? 
                           (append (get flip-ids current-history) flip-id)
                           u100)
                          false),
        total-flips: (+ (get total-flips current-history) u1),
        heads-count: (if result 
                       (+ (get heads-count current-history) u1)
                       (get heads-count current-history)),
        tails-count: (if (not result)
                       (+ (get tails-count current-history) u1)
                       (get tails-count current-history))
      }
    )
  )
)

(define-private (update-user-statistics (user principal) (retry-count uint) (confidence uint))
  (let ((current-stats (default-to
                        { total-flips: u0, total-retries: u0, average-confidence: u100, bias-score: u5000, last-flip-timestamp: u0 }
                        (map-get? flip-statistics { user: user }))))
    (map-set flip-statistics
      { user: user }
      {
        total-flips: (+ (get total-flips current-stats) u1),
        total-retries: (+ (get total-retries current-stats) retry-count),
        average-confidence: (/ (+ (* (get average-confidence current-stats) (get total-flips current-stats))
                                   confidence)
                                (+ (get total-flips current-stats) u1)),
        bias-score: (calculate-bias-score user),
        last-flip-timestamp: stacks-block-height
      }
    )
  )
)

(define-private (calculate-bias-score (user principal))
  (match (map-get? flip-history { user: user })
    history
    (let ((total (get total-flips history))
          (heads-count (get heads-count history)))
      (if (> total u0)
        (/ (* heads-count u10000) total)
        u5000
      )
    )
    u5000
  )
)

(define-private (record-trace-span (trace-id (buff 16)) (flip-id uint) (start uint) (end uint) (tags (string-ascii 100)))
  (map-set trace-spans
    { trace-id: trace-id }
    {
      flip-id: flip-id,
      start-time: start,
      end-time: end,
      duration: (- end start),
      tags: tags
    }
  )
)

(define-private (calculate-backoff-duration (retry-count uint))
  (* retry-count retry-backoff-multiplier)
)

(define-private (update-global-fairness-score)
  (let ((total (var-get total-flips))
        (heads-total (var-get total-heads)))
    (if (> total u0)
      (var-set global-fairness-score (/ (* heads-total u10000) total))
      true
    )
  )
)

(define-private (execute-single-retry (attempt uint) (state { original-flip-id: uint, max-attempts: uint }))
  (if (<= attempt (get max-attempts state))
    (let ((flip-id (var-get next-flip-id))
          (original-flip (unwrap-panic (map-get? flips { flip-id: (get original-flip-id state) })))
          (trace-id (generate-trace-id flip-id tx-sender))
          (backoff (calculate-backoff-duration attempt))
          (randomness (calculate-randomness (+ flip-id attempt) (+ stacks-block-height backoff)))
          (result (determine-flip-result randomness))
          (confidence (calculate-confidence-score attempt)))
      
      (map-set retry-metadata
        { flip-id: flip-id }
        {
          original-flip-id: (get original-flip-id state),
          attempt-number: attempt,
          backoff-duration: backoff,
          retry-reason: "automatic-retry",
          parent-trace-id: (get trace-id original-flip)
        }
      )
      
      (map-set flips
        { flip-id: flip-id }
        {
          result: result,
          context: (get context original-flip),
          requester: tx-sender,
          timestamp: stacks-block-height,
          retry-count: attempt,
          trace-id: trace-id,
          resolved: true,
          confidence-score: confidence
        }
      )
      
      (var-set next-flip-id (+ flip-id u1))
      (var-set total-flips (+ (var-get total-flips) u1))
      
      (if result
        (var-set total-heads (+ (var-get total-heads) u1))
        (var-set total-tails (+ (var-get total-tails) u1))
      )
      
      (update-user-history tx-sender flip-id result)
      (record-trace-span trace-id flip-id stacks-block-height stacks-block-height "retry-flip")
      
      state
    )
    state
  )
)

;; public functions
(define-public (flip-coin (context (string-ascii 100)))
  (let ((flip-id (var-get next-flip-id))
        (trace-id (generate-trace-id flip-id tx-sender))
        (start-time stacks-block-height)
        (randomness (calculate-randomness flip-id stacks-block-height))
        (result (determine-flip-result randomness))
        (confidence (calculate-confidence-score u0)))
    
    (map-set flips
      { flip-id: flip-id }
      {
        result: result,
        context: context,
        requester: tx-sender,
        timestamp: stacks-block-height,
        retry-count: u0,
        trace-id: trace-id,
        resolved: true,
        confidence-score: confidence
      }
    )
    
    (var-set next-flip-id (+ flip-id u1))
    (var-set total-flips (+ (var-get total-flips) u1))
    
    (if result
      (var-set total-heads (+ (var-get total-heads) u1))
      (var-set total-tails (+ (var-get total-tails) u1))
    )
    
    (update-user-history tx-sender flip-id result)
    (update-user-statistics tx-sender u0 confidence)
    (record-trace-span trace-id flip-id start-time stacks-block-height "flip-coin")
    (update-global-fairness-score)
    
    (ok {
      flip-id: flip-id,
      result: result,
      confidence: confidence,
      trace-id: trace-id,
      timestamp: stacks-block-height
    })
  )
)

(define-public (retry-flip (original-flip-id uint) (max-attempts uint))
  (let ((original-flip (unwrap! (map-get? flips { flip-id: original-flip-id }) err-flip-not-found)))
    (asserts! (<= max-attempts max-retries) err-max-retries-exceeded)
    (asserts! (is-eq (get requester original-flip) tx-sender) err-owner-only)
    
    (begin
      (fold execute-single-retry
            (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)
            { original-flip-id: original-flip-id, max-attempts: max-attempts })
      (var-set total-retries (+ (var-get total-retries) max-attempts))
      (ok {
        total-retries: max-attempts,
        last-flip-id: (- (var-get next-flip-id) u1),
        completed: true
      })
    )
  )
)

;; read only functions
(define-read-only (get-flip (flip-id uint))
  (map-get? flips { flip-id: flip-id })
)

(define-read-only (get-flip-history (user principal))
  (map-get? flip-history { user: user })
)

(define-read-only (get-flip-statistics (user principal))
  (map-get? flip-statistics { user: user })
)

(define-read-only (get-retry-metadata (flip-id uint))
  (map-get? retry-metadata { flip-id: flip-id })
)

(define-read-only (get-trace-span (trace-id (buff 16)))
  (map-get? trace-spans { trace-id: trace-id })
)

(define-read-only (get-global-statistics)
  {
    total-flips: (var-get total-flips),
    total-heads: (var-get total-heads),
    total-tails: (var-get total-tails),
    total-retries: (var-get total-retries),
    fairness-score: (var-get global-fairness-score),
    next-flip-id: (var-get next-flip-id)
  }
)

(define-read-only (calculate-fairness-ratio (user principal))
  (match (get-flip-history user)
    history
    (let ((total (get total-flips history))
          (heads-count (get heads-count history))
          (tails-count (get tails-count history)))
      (if (> total u0)
        {
          heads-percentage: (/ (* heads-count u100) total),
          tails-percentage: (/ (* tails-count u100) total),
          is-fair: (and (>= heads-count (/ (* total u45) u100))
                       (<= heads-count (/ (* total u55) u100)))
        }
        { heads-percentage: u0, tails-percentage: u0, is-fair: true }
      )
    )
    { heads-percentage: u0, tails-percentage: u0, is-fair: true }
  )
)

(define-read-only (get-confidence-level (flip-id uint))
  (match (get-flip flip-id)
    flip-data
    (let ((confidence (get confidence-score flip-data))
          (retry-count (get retry-count flip-data)))
      {
        confidence-score: confidence,
        retry-count: retry-count,
        confidence-level: (if (>= confidence u90)
                           "high"
                           (if (>= confidence u70)
                             "medium"
                             "low"))
      }
    )
    { confidence-score: u0, retry-count: u0, confidence-level: "unknown" }
  )
)

