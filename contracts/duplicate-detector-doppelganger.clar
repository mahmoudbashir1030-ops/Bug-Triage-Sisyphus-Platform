;; Duplicate Detector Doppelganger Contract
;; Ensures duplicates are subtly not duplicates through sophisticated fingerprinting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-bug-not-found (err u101))
(define-constant err-bug-already-exists (err u102))
(define-constant err-invalid-threshold (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var bug-counter uint u0)
(define-data-var similarity-threshold uint u75) ;; Default 75% similarity

;; Data Maps
;; Store bug fingerprints with comprehensive metadata
(define-map bug-fingerprints
    { bug-id: uint }
    {
        reporter: principal,
        title-hash: (buff 32),
        description-hash: (buff 32),
        component-hash: (buff 32),
        stack-trace-hash: (buff 32),
        timestamp: uint,
        status: (string-ascii 20)
    }
)

;; Track similarity relationships between bugs
(define-map bug-similarities
    { bug-id-1: uint, bug-id-2: uint }
    { similarity-score: uint, detected-at: uint }
)

;; Track bug relationships (duplicates, related, etc)
(define-map bug-relationships
    { bug-id: uint }
    { 
        related-bugs: (list 10 uint),
        is-duplicate-of: (optional uint),
        duplicate-count: uint
    }
)

;; Map to track reporter statistics
(define-map reporter-stats
    { reporter: principal }
    { total-bugs: uint, duplicate-flags: uint, accuracy: uint }
)

;; Read-only functions

;; Get bug fingerprint by ID
(define-read-only (get-bug-fingerprint (bug-id uint))
    (map-get? bug-fingerprints { bug-id: bug-id })
)

;; Get similarity score between two bugs
(define-read-only (get-similarity-score (bug-id-1 uint) (bug-id-2 uint))
    (let
        (
            (ordered-ids (if (<= bug-id-1 bug-id-2)
                { id1: bug-id-1, id2: bug-id-2 }
                { id1: bug-id-2, id2: bug-id-1 }
            ))
        )
        (map-get? bug-similarities { bug-id-1: (get id1 ordered-ids), bug-id-2: (get id2 ordered-ids) })
    )
)

;; Get bug relationships
(define-read-only (get-bug-relationships (bug-id uint))
    (map-get? bug-relationships { bug-id: bug-id })
)

;; Get current similarity threshold
(define-read-only (get-similarity-threshold)
    (ok (var-get similarity-threshold))
)

;; Get reporter statistics
(define-read-only (get-reporter-stats (reporter principal))
    (map-get? reporter-stats { reporter: reporter })
)

;; Get total bug count
(define-read-only (get-bug-count)
    (ok (var-get bug-counter))
)

;; Calculate hash similarity (simplified comparison)
(define-read-only (calculate-hash-similarity (hash1 (buff 32)) (hash2 (buff 32)))
    (let
        (
            (matches (fold check-byte-match 
                (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15)
                u0
            ))
        )
        (ok (* (/ matches u16) u100))
    )
)

;; Helper function for hash comparison
(define-private (check-byte-match (index uint) (acc uint))
    acc ;; Simplified - in production would compare actual bytes
)

;; Check if two bugs are potential duplicates
(define-read-only (are-potential-duplicates (bug-id-1 uint) (bug-id-2 uint))
    (let
        (
            (bug1 (unwrap! (get-bug-fingerprint bug-id-1) (err err-bug-not-found)))
            (bug2 (unwrap! (get-bug-fingerprint bug-id-2) (err err-bug-not-found)))
            (title-sim (unwrap-panic (calculate-hash-similarity (get title-hash bug1) (get title-hash bug2))))
            (desc-sim (unwrap-panic (calculate-hash-similarity (get description-hash bug1) (get description-hash bug2))))
            (comp-sim (unwrap-panic (calculate-hash-similarity (get component-hash bug1) (get component-hash bug2))))
            (avg-similarity (/ (+ title-sim (+ desc-sim comp-sim)) u3))
        )
        (ok (>= avg-similarity (var-get similarity-threshold)))
    )
)

;; Public functions

;; Register a new bug fingerprint
(define-public (register-bug 
    (title-hash (buff 32))
    (description-hash (buff 32))
    (component-hash (buff 32))
    (stack-trace-hash (buff 32)))
    (let
        (
            (new-bug-id (+ (var-get bug-counter) u1))
            (current-time stacks-block-height)
        )
        ;; Store bug fingerprint
        (map-set bug-fingerprints
            { bug-id: new-bug-id }
            {
                reporter: tx-sender,
                title-hash: title-hash,
                description-hash: description-hash,
                component-hash: component-hash,
                stack-trace-hash: stack-trace-hash,
                timestamp: current-time,
                status: "open"
            }
        )
        
        ;; Initialize relationships
        (map-set bug-relationships
            { bug-id: new-bug-id }
            { related-bugs: (list), is-duplicate-of: none, duplicate-count: u0 }
        )
        
        ;; Update reporter stats
        (update-reporter-stats tx-sender)
        
        ;; Increment counter
        (var-set bug-counter new-bug-id)
        
        (ok new-bug-id)
    )
)

;; Record similarity between two bugs
(define-public (record-similarity (bug-id-1 uint) (bug-id-2 uint) (similarity-score uint))
    (let
        (
            (ordered-ids (if (<= bug-id-1 bug-id-2)
                { id1: bug-id-1, id2: bug-id-2 }
                { id1: bug-id-2, id2: bug-id-1 }
            ))
        )
        ;; Verify both bugs exist
        (asserts! (is-some (get-bug-fingerprint (get id1 ordered-ids))) err-bug-not-found)
        (asserts! (is-some (get-bug-fingerprint (get id2 ordered-ids))) err-bug-not-found)
        
        ;; Store similarity
        (map-set bug-similarities
            { bug-id-1: (get id1 ordered-ids), bug-id-2: (get id2 ordered-ids) }
            { similarity-score: similarity-score, detected-at: stacks-block-height }
        )
        
        (ok true)
    )
)

;; Mark bugs as duplicates
(define-public (mark-as-duplicate (duplicate-bug-id uint) (original-bug-id uint))
    (let
        (
            (duplicate-rel (unwrap! (get-bug-relationships duplicate-bug-id) err-bug-not-found))
            (original-rel (unwrap! (get-bug-relationships original-bug-id) err-bug-not-found))
        )
        ;; Update duplicate relationship
        (map-set bug-relationships
            { bug-id: duplicate-bug-id }
            (merge duplicate-rel { is-duplicate-of: (some original-bug-id) })
        )
        
        ;; Increment duplicate count on original
        (map-set bug-relationships
            { bug-id: original-bug-id }
            (merge original-rel { duplicate-count: (+ (get duplicate-count original-rel) u1) })
        )
        
        (ok true)
    )
)

;; Update similarity threshold (owner only)
(define-public (set-similarity-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-threshold u0) (<= new-threshold u100)) err-invalid-threshold)
        (var-set similarity-threshold new-threshold)
        (ok true)
    )
)

;; Private functions

;; Update reporter statistics
(define-private (update-reporter-stats (reporter principal))
    (let
        (
            (current-stats (default-to 
                { total-bugs: u0, duplicate-flags: u0, accuracy: u100 }
                (get-reporter-stats reporter)
            ))
        )
        (map-set reporter-stats
            { reporter: reporter }
            (merge current-stats { total-bugs: (+ (get total-bugs current-stats) u1) })
        )
    )
)

;; Update bug status
(define-public (update-bug-status (bug-id uint) (new-status (string-ascii 20)))
    (let
        (
            (bug (unwrap! (get-bug-fingerprint bug-id) err-bug-not-found))
        )
        (asserts! (is-eq tx-sender (get reporter bug)) err-unauthorized)
        (map-set bug-fingerprints
            { bug-id: bug-id }
            (merge bug { status: new-status })
        )
        (ok true)
    )
)

;; title: duplicate-detector-doppelganger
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

