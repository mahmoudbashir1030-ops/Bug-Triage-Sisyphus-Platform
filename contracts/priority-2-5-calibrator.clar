;; Priority 2.5 Calibrator Contract
;; Invents half-priorities that feel actionable with decimal precision

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-bug-not-found (err u201))
(define-constant err-invalid-priority (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-drift (err u204))

;; Priority represented as uint * 10 (e.g., 25 = 2.5, 10 = 1.0)
(define-constant min-priority u10)  ;; 1.0
(define-constant max-priority u50)  ;; 5.0

;; Data Variables
(define-data-var priority-counter uint u0)
(define-data-var default-drift-threshold uint u15) ;; 1.5 priority points

;; Data Maps
;; Store priority assignments with full history
(define-map bug-priorities
    { bug-id: uint }
    {
        current-priority: uint,
        initial-priority: uint,
        assigned-by: principal,
        last-updated: uint,
        total-changes: uint,
        status: (string-ascii 20)
    }
)

;; Track priority history for drift analysis
(define-map priority-history
    { bug-id: uint, change-index: uint }
    {
        old-priority: uint,
        new-priority: uint,
        changed-by: principal,
        changed-at: uint,
        reason: (string-ascii 50)
    }
)

;; Priority drift tracking
(define-map priority-drift
    { bug-id: uint }
    {
        total-drift: int,
        upward-changes: uint,
        downward-changes: uint,
        drift-velocity: int,
        last-calculated: uint
    }
)

;; Suggested priorities based on patterns
(define-map priority-suggestions
    { bug-id: uint }
    {
        suggested-priority: uint,
        confidence: uint,
        based-on-bugs: (list 5 uint),
        calculated-at: uint
    }
)

;; Calibrator statistics
(define-map calibrator-stats
    { calibrator: principal }
    {
        total-assignments: uint,
        avg-accuracy: uint,
        half-priority-count: uint
    }
)

;; Read-only functions

;; Get current priority for a bug
(define-read-only (get-bug-priority (bug-id uint))
    (map-get? bug-priorities { bug-id: bug-id })
)

;; Get priority history entry
(define-read-only (get-priority-history (bug-id uint) (change-index uint))
    (map-get? priority-history { bug-id: bug-id, change-index: change-index })
)

;; Get priority drift data
(define-read-only (get-priority-drift (bug-id uint))
    (map-get? priority-drift { bug-id: bug-id })
)

;; Get priority suggestion
(define-read-only (get-priority-suggestion (bug-id uint))
    (map-get? priority-suggestions { bug-id: bug-id })
)

;; Get calibrator statistics
(define-read-only (get-calibrator-stats (calibrator principal))
    (map-get? calibrator-stats { calibrator: calibrator })
)

;; Convert internal priority to decimal representation (returns priority * 10)
(define-read-only (get-priority-as-decimal (bug-id uint))
    (match (get-bug-priority bug-id)
        priority-data (ok (get current-priority priority-data))
        (err err-bug-not-found)
    )
)

;; Check if priority is a half-priority (ends in 5)
(define-read-only (is-half-priority (priority uint))
    (ok (is-eq (mod priority u10) u5))
)

;; Calculate priority drift velocity
(define-read-only (calculate-drift-velocity (bug-id uint))
    (match (get-priority-drift bug-id)
        drift-data 
            (let
                (
                    (time-elapsed (- stacks-block-height (get last-calculated drift-data)))
                    (velocity (if (> time-elapsed u0)
                        (/ (get total-drift drift-data) (to-int time-elapsed))
                        (get drift-velocity drift-data)
                    ))
                )
                (ok velocity)
            )
        (ok 0)
    )
)

;; Get total priority changes
(define-read-only (get-total-priority-changes)
    (ok (var-get priority-counter))
)

;; Determine if bug has high priority drift
(define-read-only (has-high-priority-drift (bug-id uint))
    (match (get-priority-drift bug-id)
        drift-data
            (ok (> (if (< (get total-drift drift-data) 0)
                (* (get total-drift drift-data) -1)
                (get total-drift drift-data)
            ) (to-int (var-get default-drift-threshold))))
        (ok false)
    )
)

;; Public functions

;; Assign initial priority to a bug
(define-public (assign-priority (bug-id uint) (priority uint))
    (begin
        ;; Validate priority range
        (asserts! (and (>= priority min-priority) (<= priority max-priority)) err-invalid-priority)
        
        ;; Check bug doesn't already have priority
        (asserts! (is-none (get-bug-priority bug-id)) err-invalid-priority)
        
        ;; Store priority assignment
        (map-set bug-priorities
            { bug-id: bug-id }
            {
                current-priority: priority,
                initial-priority: priority,
                assigned-by: tx-sender,
                last-updated: stacks-block-height,
                total-changes: u0,
                status: "active"
            }
        )
        
        ;; Initialize drift tracking
        (map-set priority-drift
            { bug-id: bug-id }
            {
                total-drift: 0,
                upward-changes: u0,
                downward-changes: u0,
                drift-velocity: 0,
                last-calculated: stacks-block-height
            }
        )
        
        ;; Update calibrator stats
        (update-calibrator-stats tx-sender priority)
        
        (ok true)
    )
)

;; Update priority with reason
(define-public (update-priority (bug-id uint) (new-priority uint) (reason (string-ascii 50)))
    (let
        (
            (current-data (unwrap! (get-bug-priority bug-id) err-bug-not-found))
            (old-priority (get current-priority current-data))
            (change-index (get total-changes current-data))
            (priority-diff (- (to-int new-priority) (to-int old-priority)))
        )
        ;; Validate new priority
        (asserts! (and (>= new-priority min-priority) (<= new-priority max-priority)) err-invalid-priority)
        
        ;; Update priority
        (map-set bug-priorities
            { bug-id: bug-id }
            (merge current-data {
                current-priority: new-priority,
                last-updated: stacks-block-height,
                total-changes: (+ change-index u1)
            })
        )
        
        ;; Record in history
        (map-set priority-history
            { bug-id: bug-id, change-index: change-index }
            {
                old-priority: old-priority,
                new-priority: new-priority,
                changed-by: tx-sender,
                changed-at: stacks-block-height,
                reason: reason
            }
        )
        
        ;; Update drift tracking
        (update-drift-tracking bug-id priority-diff)
        
        ;; Increment counter
        (var-set priority-counter (+ (var-get priority-counter) u1))
        
        (ok true)
    )
)

;; Suggest priority based on similar bugs
(define-public (suggest-priority (bug-id uint) (similar-bugs (list 5 uint)) (confidence uint))
    (let
        (
            (avg-priority (calculate-average-priority similar-bugs))
        )
        (map-set priority-suggestions
            { bug-id: bug-id }
            {
                suggested-priority: avg-priority,
                confidence: confidence,
                based-on-bugs: similar-bugs,
                calculated-at: stacks-block-height
            }
        )
        (ok avg-priority)
    )
)

;; Recalibrate priority based on drift
(define-public (recalibrate-priority (bug-id uint))
    (let
        (
            (current-data (unwrap! (get-bug-priority bug-id) err-bug-not-found))
            (drift-data (unwrap! (get-priority-drift bug-id) err-bug-not-found))
            (suggested (get-priority-suggestion bug-id))
            (new-priority (match suggested
                suggestion (get suggested-priority suggestion)
                (get current-priority current-data)
            ))
        )
        ;; Only recalibrate if drift is significant
        (asserts! (unwrap! (has-high-priority-drift bug-id) err-invalid-drift) err-invalid-drift)
        
        (update-priority bug-id new-priority "automated-recalibration")
    )
)

;; Set drift threshold (owner only)
(define-public (set-drift-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set default-drift-threshold new-threshold)
        (ok true)
    )
)

;; Archive bug priority
(define-public (archive-priority (bug-id uint))
    (let
        (
            (current-data (unwrap! (get-bug-priority bug-id) err-bug-not-found))
        )
        (asserts! (is-eq tx-sender (get assigned-by current-data)) err-unauthorized)
        (map-set bug-priorities
            { bug-id: bug-id }
            (merge current-data { status: "archived" })
        )
        (ok true)
    )
)

;; Private functions

;; Update drift tracking
(define-private (update-drift-tracking (bug-id uint) (priority-change int))
    (let
        (
            (drift-data (unwrap-panic (get-priority-drift bug-id)))
            (new-total-drift (+ (get total-drift drift-data) priority-change))
            (new-upward (if (> priority-change 0)
                (+ (get upward-changes drift-data) u1)
                (get upward-changes drift-data)
            ))
            (new-downward (if (< priority-change 0)
                (+ (get downward-changes drift-data) u1)
                (get downward-changes drift-data)
            ))
        )
        (map-set priority-drift
            { bug-id: bug-id }
            {
                total-drift: new-total-drift,
                upward-changes: new-upward,
                downward-changes: new-downward,
                drift-velocity: priority-change,
                last-calculated: stacks-block-height
            }
        )
    )
)

;; Calculate average priority from list
(define-private (calculate-average-priority (bug-list (list 5 uint)))
    (let
        (
            (total (fold sum-priorities bug-list u0))
            (count (len bug-list))
        )
        (if (> count u0)
            (/ total count)
            u25  ;; Default to 2.5
        )
    )
)

;; Helper to sum priorities
(define-private (sum-priorities (bug-id uint) (acc uint))
    (match (get-bug-priority bug-id)
        priority-data (+ acc (get current-priority priority-data))
        acc
    )
)

;; Update calibrator statistics
(define-private (update-calibrator-stats (calibrator principal) (priority uint))
    (let
        (
            (current-stats (default-to
                { total-assignments: u0, avg-accuracy: u100, half-priority-count: u0 }
                (get-calibrator-stats calibrator)
            ))
            (is-half (unwrap-panic (is-half-priority priority)))
        )
        (map-set calibrator-stats
            { calibrator: calibrator }
            {
                total-assignments: (+ (get total-assignments current-stats) u1),
                avg-accuracy: (get avg-accuracy current-stats),
                half-priority-count: (if is-half
                    (+ (get half-priority-count current-stats) u1)
                    (get half-priority-count current-stats)
                )
            }
        )
    )
)

;; title: priority-2-5-calibrator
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

