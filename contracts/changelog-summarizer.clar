;; Changelog Summarizer Contract
;; Clusters commits into coherent narratives

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-COMMIT (err u101))
(define-constant ERR-COMMIT-EXISTS (err u102))
(define-constant ERR-NOT-FOUND (err u103))
(define-constant ERR-INVALID-TYPE (err u104))
(define-constant ERR-INVALID-CLUSTER (err u105))
(define-constant ERR-VERSION-EXISTS (err u106))

;; Change types
(define-constant TYPE-FEATURE u1)
(define-constant TYPE-BUGFIX u2)
(define-constant TYPE-REFACTOR u3)
(define-constant TYPE-DOCS u4)
(define-constant TYPE-TEST u5)
(define-constant TYPE-CHORE u6)

;; Data Variables
(define-data-var commit-counter uint u0)
(define-data-var cluster-counter uint u0)
(define-data-var version-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Store commit details
(define-map commits
  { commit-id: uint }
  {
    hash: (string-ascii 40),
    message: (string-utf8 256),
    author: principal,
    timestamp: uint,
    change-type: uint,
    cluster-id: uint,
    version-id: uint
  }
)

;; Store commit hash to ID mapping
(define-map commit-hash-to-id
  { hash: (string-ascii 40) }
  { commit-id: uint }
)

;; Store cluster information
(define-map clusters
  { cluster-id: uint }
  {
    name: (string-utf8 64),
    description: (string-utf8 256),
    change-type: uint,
    commit-count: uint,
    created-at: uint,
    version-id: uint
  }
)

;; Store version information
(define-map versions
  { version-id: uint }
  {
    version-number: (string-ascii 16),
    release-date: uint,
    total-commits: uint,
    cluster-count: uint,
    released: bool
  }
)

;; Track commits by type
(define-map commits-by-type
  { change-type: uint }
  { count: uint }
)

;; Store narrative summaries
(define-map cluster-narratives
  { cluster-id: uint }
  { narrative: (string-utf8 512) }
)

;; Read-only functions

(define-read-only (get-commit (commit-id uint))
  (map-get? commits { commit-id: commit-id })
)

(define-read-only (get-commit-by-hash (hash (string-ascii 40)))
  (match (map-get? commit-hash-to-id { hash: hash })
    entry (map-get? commits { commit-id: (get commit-id entry) })
    none
  )
)

(define-read-only (get-cluster (cluster-id uint))
  (map-get? clusters { cluster-id: cluster-id })
)

(define-read-only (get-version (version-id uint))
  (map-get? versions { version-id: version-id })
)

(define-read-only (get-cluster-narrative (cluster-id uint))
  (map-get? cluster-narratives { cluster-id: cluster-id })
)

(define-read-only (get-commit-count)
  (var-get commit-counter)
)

(define-read-only (get-cluster-count)
  (var-get cluster-counter)
)

(define-read-only (get-version-count)
  (var-get version-counter)
)

(define-read-only (get-commits-by-type-count (change-type uint))
  (default-to { count: u0 } (map-get? commits-by-type { change-type: change-type }))
)

(define-read-only (is-valid-change-type (change-type uint))
  (and (>= change-type TYPE-FEATURE) (<= change-type TYPE-CHORE))
)

(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Public functions

(define-public (submit-commit 
    (hash (string-ascii 40))
    (message (string-utf8 256))
    (change-type uint)
    (cluster-id uint)
    (version-id uint))
  (let
    (
      (new-commit-id (+ (var-get commit-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-change-type change-type) ERR-INVALID-TYPE)
    (asserts! (is-none (map-get? commit-hash-to-id { hash: hash })) ERR-COMMIT-EXISTS)
    (asserts! (> (len message) u0) ERR-INVALID-COMMIT)
    
    ;; Store commit
    (map-set commits
      { commit-id: new-commit-id }
      {
        hash: hash,
        message: message,
        author: tx-sender,
        timestamp: current-time,
        change-type: change-type,
        cluster-id: cluster-id,
        version-id: version-id
      }
    )
    
    ;; Map hash to ID
    (map-set commit-hash-to-id
      { hash: hash }
      { commit-id: new-commit-id }
    )
    
    ;; Update type counter
    (map-set commits-by-type
      { change-type: change-type }
      { count: (+ (get count (get-commits-by-type-count change-type)) u1) }
    )
    
    ;; Increment counter
    (var-set commit-counter new-commit-id)
    
    (ok new-commit-id)
  )
)

(define-public (create-cluster
    (name (string-utf8 64))
    (description (string-utf8 256))
    (change-type uint)
    (version-id uint))
  (let
    (
      (new-cluster-id (+ (var-get cluster-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-change-type change-type) ERR-INVALID-TYPE)
    (asserts! (> (len name) u0) ERR-INVALID-CLUSTER)
    
    ;; Store cluster
    (map-set clusters
      { cluster-id: new-cluster-id }
      {
        name: name,
        description: description,
        change-type: change-type,
        commit-count: u0,
        created-at: current-time,
        version-id: version-id
      }
    )
    
    ;; Increment counter
    (var-set cluster-counter new-cluster-id)
    
    (ok new-cluster-id)
  )
)

(define-public (create-version
    (version-number (string-ascii 16)))
  (let
    (
      (new-version-id (+ (var-get version-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len version-number) u0) ERR-INVALID-COMMIT)
    
    ;; Store version
    (map-set versions
      { version-id: new-version-id }
      {
        version-number: version-number,
        release-date: current-time,
        total-commits: u0,
        cluster-count: u0,
        released: false
      }
    )
    
    ;; Increment counter
    (var-set version-counter new-version-id)
    
    (ok new-version-id)
  )
)

(define-public (set-cluster-narrative
    (cluster-id uint)
    (narrative (string-utf8 512)))
  (begin
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? clusters { cluster-id: cluster-id })) ERR-NOT-FOUND)
    (asserts! (> (len narrative) u0) ERR-INVALID-COMMIT)
    
    ;; Store narrative
    (map-set cluster-narratives
      { cluster-id: cluster-id }
      { narrative: narrative }
    )
    
    (ok true)
  )
)

(define-public (release-version (version-id uint))
  (let
    (
      (version-data (unwrap! (map-get? versions { version-id: version-id }) ERR-NOT-FOUND))
    )
    ;; Validations
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get released version-data)) ERR-VERSION-EXISTS)
    
    ;; Update version
    (map-set versions
      { version-id: version-id }
      (merge version-data { released: true })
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

;; title: changelog-summarizer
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

