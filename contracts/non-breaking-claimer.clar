;; Non-Breaking Claimer Contract
;; States with confidence what probably won't break

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-CHANGE (err u201))
(define-constant ERR-CHANGE-EXISTS (err u202))
(define-constant ERR-NOT-FOUND (err u203))
(define-constant ERR-INVALID-CONFIDENCE (err u204))
(define-constant ERR-ALREADY-ASSESSED (err u205))
(define-constant ERR-INVALID-IMPACT (err u206))

;; Impact levels
(define-constant IMPACT-NONE u0)
(define-constant IMPACT-LOW u1)
(define-constant IMPACT-MEDIUM u2)
(define-constant IMPACT-HIGH u3)
(define-constant IMPACT-CRITICAL u4)

;; Confidence thresholds
(define-constant CONFIDENCE-MIN u0)
(define-constant CONFIDENCE-MAX u100)
(define-constant CONFIDENCE-HIGH-THRESHOLD u80)
(define-constant CONFIDENCE-MEDIUM-THRESHOLD u50)

;; Data Variables
(define-data-var change-counter uint u0)
(define-data-var assessment-counter uint u0)
(define-data-var total-breaking-changes uint u0)
(define-data-var total-non-breaking-changes uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Store change details
(define-map changes
  { change-id: uint }
  {
    description: (string-utf8 256),
    change-hash: (string-ascii 40),
    submitter: principal,
    timestamp: uint,
    impact-level: uint,
    is-breaking: bool,
    assessed: bool
  }
)

;; Map change hash to ID
(define-map change-hash-to-id
  { hash: (string-ascii 40) }
  { change-id: uint }
)

;; Store impact assessments
(define-map assessments
  { assessment-id: uint }
  {
    change-id: uint,
    is-breaking: bool,
    confidence-score: uint,
    assessor: principal,
    reasoning: (string-utf8 256),
    timestamp: uint,
    version-from: (string-ascii 16),
    version-to: (string-ascii 16)
  }
)

;; Map change to assessment
(define-map change-to-assessment
  { change-id: uint }
  { assessment-id: uint }
)

;; Store compatibility records
(define-map compatibility-matrix
  { from-version: (string-ascii 16), to-version: (string-ascii 16) }
  {
    is-compatible: bool,
    confidence: uint,
    breaking-count: uint,
    total-changes: uint
  }
)

;; Track breaking changes by impact
(define-map breaking-by-impact
  { impact-level: uint }
  { count: uint }
)

;; Store confidence ratings
(define-map assessor-stats
  { assessor: principal }
  {
    total-assessments: uint,
    average-confidence: uint,
    breaking-identified: uint,
    non-breaking-identified: uint
  }
)

;; Read-only functions

(define-read-only (get-change (change-id uint))
  (map-get? changes { change-id: change-id })
)

(define-read-only (get-change-by-hash (hash (string-ascii 40)))
  (match (map-get? change-hash-to-id { hash: hash })
    entry (map-get? changes { change-id: (get change-id entry) })
    none
  )
)

(define-read-only (get-assessment (assessment-id uint))
  (map-get? assessments { assessment-id: assessment-id })
)

(define-read-only (get-assessment-for-change (change-id uint))
  (match (map-get? change-to-assessment { change-id: change-id })
    entry (map-get? assessments { assessment-id: (get assessment-id entry) })
    none
  )
)

(define-read-only (get-compatibility
    (from-version (string-ascii 16))
    (to-version (string-ascii 16)))
  (map-get? compatibility-matrix { from-version: from-version, to-version: to-version })
)

(define-read-only (get-assessor-stats (assessor principal))
  (map-get? assessor-stats { assessor: assessor })
)

(define-read-only (get-change-count)
  (var-get change-counter)
)

(define-read-only (get-assessment-count)
  (var-get assessment-counter)
)

(define-read-only (get-breaking-change-count)
  (var-get total-breaking-changes)
)

(define-read-only (get-non-breaking-change-count)
  (var-get total-non-breaking-changes)
)

(define-read-only (get-breaking-by-impact-count (impact-level uint))
  (default-to { count: u0 } (map-get? breaking-by-impact { impact-level: impact-level }))
)

(define-read-only (is-valid-impact-level (impact-level uint))
  (and (>= impact-level IMPACT-NONE) (<= impact-level IMPACT-CRITICAL))
)

(define-read-only (is-valid-confidence (confidence uint))
  (and (>= confidence CONFIDENCE-MIN) (<= confidence CONFIDENCE-MAX))
)

(define-read-only (is-high-confidence (confidence uint))
  (>= confidence CONFIDENCE-HIGH-THRESHOLD)
)

(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Public functions

(define-public (register-change
    (description (string-utf8 256))
    (change-hash (string-ascii 40))
    (impact-level uint))
  (let
    (
      (new-change-id (+ (var-get change-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-impact-level impact-level) ERR-INVALID-IMPACT)
    (asserts! (is-none (map-get? change-hash-to-id { hash: change-hash })) ERR-CHANGE-EXISTS)
    (asserts! (> (len description) u0) ERR-INVALID-CHANGE)
    
    ;; Store change
    (map-set changes
      { change-id: new-change-id }
      {
        description: description,
        change-hash: change-hash,
        submitter: tx-sender,
        timestamp: current-time,
        impact-level: impact-level,
        is-breaking: false,
        assessed: false
      }
    )
    
    ;; Map hash to ID
    (map-set change-hash-to-id
      { hash: change-hash }
      { change-id: new-change-id }
    )
    
    ;; Increment counter
    (var-set change-counter new-change-id)
    
    (ok new-change-id)
  )
)

(define-public (submit-assessment
    (change-id uint)
    (is-breaking bool)
    (confidence-score uint)
    (reasoning (string-utf8 256))
    (version-from (string-ascii 16))
    (version-to (string-ascii 16)))
  (let
    (
      (new-assessment-id (+ (var-get assessment-counter) u1))
      (current-time stacks-block-height)
      (change-data (unwrap! (map-get? changes { change-id: change-id }) ERR-NOT-FOUND))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get assessed change-data)) ERR-ALREADY-ASSESSED)
    (asserts! (is-valid-confidence confidence-score) ERR-INVALID-CONFIDENCE)
    (asserts! (> (len reasoning) u0) ERR-INVALID-CHANGE)
    
    ;; Store assessment
    (map-set assessments
      { assessment-id: new-assessment-id }
      {
        change-id: change-id,
        is-breaking: is-breaking,
        confidence-score: confidence-score,
        assessor: tx-sender,
        reasoning: reasoning,
        timestamp: current-time,
        version-from: version-from,
        version-to: version-to
      }
    )
    
    ;; Link change to assessment
    (map-set change-to-assessment
      { change-id: change-id }
      { assessment-id: new-assessment-id }
    )
    
    ;; Update change status
    (map-set changes
      { change-id: change-id }
      (merge change-data { is-breaking: is-breaking, assessed: true })
    )
    
    ;; Update counters
    (if is-breaking
      (begin
        (var-set total-breaking-changes (+ (var-get total-breaking-changes) u1))
        (map-set breaking-by-impact
          { impact-level: (get impact-level change-data) }
          { count: (+ (get count (get-breaking-by-impact-count (get impact-level change-data))) u1) }
        )
      )
      (var-set total-non-breaking-changes (+ (var-get total-non-breaking-changes) u1))
    )
    
    ;; Update assessor stats
    (unwrap-panic (update-assessor-stats tx-sender is-breaking confidence-score))
    
    ;; Increment assessment counter
    (var-set assessment-counter new-assessment-id)
    
    (ok new-assessment-id)
  )
)

(define-public (set-compatibility
    (from-version (string-ascii 16))
    (to-version (string-ascii 16))
    (is-compatible bool)
    (confidence uint)
    (breaking-count uint)
    (total-changes uint))
  (begin
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-confidence confidence) ERR-INVALID-CONFIDENCE)
    
    ;; Store compatibility
    (map-set compatibility-matrix
      { from-version: from-version, to-version: to-version }
      {
        is-compatible: is-compatible,
        confidence: confidence,
        breaking-count: breaking-count,
        total-changes: total-changes
      }
    )
    
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Private functions

(define-private (update-assessor-stats
    (assessor principal)
    (is-breaking bool)
    (confidence uint))
  (let
    (
      (current-stats (default-to
        { total-assessments: u0, average-confidence: u0, breaking-identified: u0, non-breaking-identified: u0 }
        (map-get? assessor-stats { assessor: assessor })
      ))
      (new-total (+ (get total-assessments current-stats) u1))
      (new-avg (/ (+ (* (get average-confidence current-stats) (get total-assessments current-stats)) confidence) new-total))
    )
    (map-set assessor-stats
      { assessor: assessor }
      {
        total-assessments: new-total,
        average-confidence: new-avg,
        breaking-identified: (if is-breaking (+ (get breaking-identified current-stats) u1) (get breaking-identified current-stats)),
        non-breaking-identified: (if (not is-breaking) (+ (get non-breaking-identified current-stats) u1) (get non-breaking-identified current-stats))
      }
    )
    (ok true)
  )
)


;; read only functions
;;

;; private functions
;;

