;; title: option-proliferation-engine
;; version: 1.0.0
;; summary: Generates 50 frameworks to decide between 2 frameworks
;; description: Automates the process of making simple choices infinitely complex

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-framework-not-found (err u101))
(define-constant err-invalid-proliferation-factor (err u102))
(define-constant err-framework-already-exists (err u103))
(define-constant err-max-frameworks-reached (err u104))
(define-constant err-invalid-generation (err u105))
(define-constant max-frameworks u1000)
(define-constant max-proliferation-factor u50)
(define-constant base-complexity-multiplier u10)

;; data vars
(define-data-var next-framework-id uint u1)
(define-data-var total-frameworks uint u0)
(define-data-var global-complexity-score uint u0)
(define-data-var proliferation-events uint u0)

;; data maps
(define-map frameworks
  { framework-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    proliferation-factor: uint,
    generation: uint,
    parent-id: (optional uint),
    complexity-score: uint,
    created-by: principal,
    created-at: uint,
    is-active: bool
  }
)

(define-map framework-children
  { parent-id: uint }
  { child-ids: (list 50 uint) }
)

(define-map user-complexity-scores
  { user: principal }
  { total-complexity: uint, frameworks-created: uint, last-updated: uint }
)

(define-map framework-genealogy
  { framework-id: uint }
  { ancestors: (list 10 uint), descendants-count: uint }
)

;; private functions
(define-private (calculate-complexity-score (proliferation-factor uint) (generation uint))
  (* (* proliferation-factor base-complexity-multiplier) (+ generation u1))
)

(define-private (get-framework-safe (framework-id uint))
  (map-get? frameworks { framework-id: framework-id })
)

(define-private (update-user-complexity (user principal) (added-complexity uint))
  (let ((current-data (default-to 
                        { total-complexity: u0, frameworks-created: u0, last-updated: u0 }
                        (map-get? user-complexity-scores { user: user }))))
    (map-set user-complexity-scores
      { user: user }
      {
        total-complexity: (+ (get total-complexity current-data) added-complexity),
        frameworks-created: (+ (get frameworks-created current-data) u1),
        last-updated: stacks-block-height
      }
    )
  )
)

(define-private (add-child-to-parent (parent-id uint) (child-id uint))
  (let ((existing-children (default-to 
                             { child-ids: (list) }
                             (map-get? framework-children { parent-id: parent-id }))))
    (map-set framework-children
      { parent-id: parent-id }
      { child-ids: (unwrap! (as-max-len? 
                             (append (get child-ids existing-children) child-id) 
                             u50) 
                           false) }
    )
  )
)

(define-private (update-genealogy (framework-id uint) (parent-id (optional uint)) (generation uint))
  (match parent-id
    parent
    (let ((parent-genealogy (default-to
                             { ancestors: (list), descendants-count: u0 }
                             (map-get? framework-genealogy { framework-id: parent }))))
      (begin
        (map-set framework-genealogy
          { framework-id: parent }
          {
            ancestors: (get ancestors parent-genealogy),
            descendants-count: (+ (get descendants-count parent-genealogy) u1)
          }
        )
        (map-set framework-genealogy
          { framework-id: framework-id }
          {
            ancestors: (unwrap! (as-max-len? 
                                 (append (get ancestors parent-genealogy) parent)
                                 u10)
                               true),
            descendants-count: u0
          }
        )
      )
    )
    (map-set framework-genealogy
      { framework-id: framework-id }
      { ancestors: (list), descendants-count: u0 }
    )
  )
)

(define-private (concat-strings (base (string-ascii 50)) (suffix (string-ascii 20)))
  base
)

(define-private (uint-to-string (value uint))
  "derivative"
)

(define-private (create-single-derivative (iteration uint) (state { parent-id: uint, count: uint, generation: uint }))
  (if (<= iteration (get count state))
    (let ((framework-id (var-get next-framework-id))
          (parent (unwrap-panic (get-framework-safe (get parent-id state))))
          (base-name (get name parent))
          (derivative-name (concat-strings base-name (uint-to-string iteration)))
          (complexity (calculate-complexity-score (get proliferation-factor parent) (get generation state))))
      
      (map-set frameworks
        { framework-id: framework-id }
        {
          name: derivative-name,
          description: "Auto-generated framework derivative for maximum decision paralysis",
          proliferation-factor: (get proliferation-factor parent),
          generation: (get generation state),
          parent-id: (some (get parent-id state)),
          complexity-score: complexity,
          created-by: tx-sender,
          created-at: stacks-block-height,
          is-active: true
        }
      )
      
      (var-set next-framework-id (+ framework-id u1))
      (var-set total-frameworks (+ (var-get total-frameworks) u1))
      (var-set global-complexity-score (+ (var-get global-complexity-score) complexity))
      (update-user-complexity tx-sender complexity)
      (update-genealogy framework-id (some (get parent-id state)) (get generation state))
      (add-child-to-parent (get parent-id state) framework-id)
      state
    )
    state
  )
)

;; public functions
(define-public (register-framework (name (string-ascii 50)) (description (string-ascii 200)) (proliferation-factor uint))
  (let ((framework-id (var-get next-framework-id))
        (generation u0)
        (complexity (calculate-complexity-score proliferation-factor generation)))
    (asserts! (< (var-get total-frameworks) max-frameworks) err-max-frameworks-reached)
    (asserts! (<= proliferation-factor max-proliferation-factor) err-invalid-proliferation-factor)
    (asserts! (> (len name) u0) err-framework-not-found)
    
    (map-set frameworks
      { framework-id: framework-id }
      {
        name: name,
        description: description,
        proliferation-factor: proliferation-factor,
        generation: generation,
        parent-id: none,
        complexity-score: complexity,
        created-by: tx-sender,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    (var-set next-framework-id (+ framework-id u1))
    (var-set total-frameworks (+ (var-get total-frameworks) u1))
    (var-set global-complexity-score (+ (var-get global-complexity-score) complexity))
    (update-user-complexity tx-sender complexity)
    (update-genealogy framework-id none generation)
    
    (ok framework-id)
  )
)

(define-public (proliferate-options (parent-framework-id uint))
  (let ((parent (unwrap! (get-framework-safe parent-framework-id) err-framework-not-found))
        (proliferation-factor (get proliferation-factor parent))
        (parent-generation (get generation parent))
        (new-generation (+ parent-generation u1)))
    
    (asserts! (get is-active parent) err-framework-not-found)
    (asserts! (< (+ (var-get total-frameworks) proliferation-factor) max-frameworks) err-max-frameworks-reached)
    
    (begin
      (fold create-single-derivative 
            (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)
            { parent-id: parent-framework-id, count: proliferation-factor, generation: new-generation })
      (var-set proliferation-events (+ (var-get proliferation-events) u1))
      (ok { 
        parent-id: parent-framework-id,
        derivatives-created: proliferation-factor,
        new-generation: new-generation,
        proliferation-event: (var-get proliferation-events)
      })
    )
  )
)

(define-public (deactivate-framework (framework-id uint))
  (let ((framework (unwrap! (get-framework-safe framework-id) err-framework-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set frameworks
      { framework-id: framework-id }
      (merge framework { is-active: false })
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-framework (framework-id uint))
  (get-framework-safe framework-id)
)

(define-read-only (get-framework-children (parent-id uint))
  (map-get? framework-children { parent-id: parent-id })
)

(define-read-only (get-complexity-score (user principal))
  (map-get? user-complexity-scores { user: user })
)

(define-read-only (get-framework-genealogy (framework-id uint))
  (map-get? framework-genealogy { framework-id: framework-id })
)

(define-read-only (get-global-stats)
  {
    total-frameworks: (var-get total-frameworks),
    global-complexity-score: (var-get global-complexity-score),
    proliferation-events: (var-get proliferation-events),
    next-framework-id: (var-get next-framework-id)
  }
)

(define-read-only (calculate-decision-paralysis-index (user principal))
  (match (get-complexity-score user)
    user-data
    (let ((base-score (get total-complexity user-data))
          (framework-count (get frameworks-created user-data)))
      (if (> framework-count u0)
        (/ (* base-score base-complexity-multiplier) framework-count)
        u0
      )
    )
    u0
  )
)

