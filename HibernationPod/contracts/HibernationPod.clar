;; HibernationPod - Biological Asset Dormancy System
;; Put your tokens into deep sleep with a medical team on standby

(define-data-var head-physician principal tx-sender)

;; Sleep parameters
(define-constant MIN-HIBERNATION u144)
(define-constant MAX-HIBERNATION u52560)
(define-constant MIN-AWAKENING-WINDOW u144)
(define-constant DEFAULT-AWAKENING-WINDOW u4320)

;; Medical team status
(define-constant MEDIC-ON-DUTY u1)
(define-constant MEDIC-OFF-DUTY u0)

;; Pod registry
(define-map hibernation-pods
    { sleeper: principal }
    {
        reserves: uint,
        awakening-block: uint,
        sleep-cycles: uint,
        medic: (optional principal),
        medic-status: uint,
        awakening-window: uint,
        last-vitals: uint
    }
)

;; Medical errors
(define-constant ERR-DIAGNOSIS-FAILED (err u100))
(define-constant ERR-POD-MISSING (err u101))
(define-constant ERR-POD-OCCUPIED (err u102))
(define-constant ERR-STILL-SLEEPING (err u103))
(define-constant ERR-AWAKENING-FAILED (err u104))
(define-constant ERR-RESERVES-LOW (err u105))
(define-constant ERR-INVALID-HIBERNATION (err u106))
(define-constant ERR-INVALID-EXTENSION (err u107))
(define-constant ERR-NO-MEDIC (err u109))
(define-constant ERR-MEDIC-UNAVAILABLE (err u110))

;; Diagnostic functions
(define-read-only (check-vitals (sleeper principal))
    (map-get? hibernation-pods { sleeper: sleeper })
)

(define-read-only (is-awake (sleeper principal))
    (match (check-vitals sleeper)
        pod (>= block-height (get awakening-block pod))
        false
    )
)

(define-read-only (sleep-countdown (sleeper principal))
    (match (check-vitals sleeper)
        pod (if (>= block-height (get awakening-block pod))
                u0
                (- (get awakening-block pod) block-height))
        u0
    )
)

(define-read-only (can-medic-revive (sleeper principal) (medic principal))
    (match (check-vitals sleeper)
        pod (let (
            (window-end (+ (get awakening-block pod) (get awakening-window pod)))
            (vitals-gap (- block-height (get last-vitals pod)))
        )
        (and
            (is-eq (some medic) (get medic pod))
            (is-eq (get medic-status pod) MEDIC-ON-DUTY)
            (or (>= block-height window-end)
                (>= vitals-gap (get awakening-window pod)))
        ))
        false
    )
)

;; Medical procedures
(define-public (enter-hibernation (sleep-cycles uint) (medic (optional principal)) (awakening-window uint))
    (let (
        (awakening-block (+ block-height sleep-cycles))
        (final-window (if (< awakening-window MIN-AWAKENING-WINDOW) 
                        DEFAULT-AWAKENING-WINDOW awakening-window))
    )
    (asserts! (is-none (check-vitals tx-sender)) ERR-POD-OCCUPIED)
    (asserts! (and (>= sleep-cycles MIN-HIBERNATION) 
                   (<= sleep-cycles MAX-HIBERNATION)) ERR-INVALID-HIBERNATION)
    
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        {
            reserves: u0,
            awakening-block: awakening-block,
            sleep-cycles: sleep-cycles,
            medic: medic,
            medic-status: (if (is-some medic) MEDIC-ON-DUTY MEDIC-OFF-DUTY),
            awakening-window: final-window,
            last-vitals: block-height
        }
    ))
    )
)

(define-public (prolong-sleep (extra-cycles uint))
    (let (
        (pod (unwrap! (check-vitals tx-sender) ERR-POD-MISSING))
        (new-awakening (+ (get awakening-block pod) extra-cycles))
        (new-cycles (+ (get sleep-cycles pod) extra-cycles))
    )
    (asserts! (>= extra-cycles MIN-HIBERNATION) ERR-INVALID-EXTENSION)
    (asserts! (<= new-cycles MAX-HIBERNATION) ERR-INVALID-HIBERNATION)
    
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        (merge pod {
            awakening-block: new-awakening,
            sleep-cycles: new-cycles,
            last-vitals: block-height
        })
    ))
    )
)

(define-public (assign-medic (new-medic (optional principal)))
    (let (
        (pod (unwrap! (check-vitals tx-sender) ERR-POD-MISSING))
    )
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        (merge pod {
            medic: new-medic,
            medic-status: (if (is-some new-medic) MEDIC-ON-DUTY MEDIC-OFF-DUTY),
            last-vitals: block-height
        })
    ))
    )
)

(define-public (store-reserves (amount uint))
    (let (
        (pod (unwrap! (check-vitals tx-sender) ERR-POD-MISSING))
    )
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        (merge pod {
            reserves: (+ (get reserves pod) amount),
            last-vitals: block-height
        })
    ))
    )
)

(define-public (withdraw-reserves (amount uint))
    (let (
        (pod (unwrap! (check-vitals tx-sender) ERR-POD-MISSING))
    )
    (asserts! (>= block-height (get awakening-block pod)) ERR-STILL-SLEEPING)
    (asserts! (<= amount (get reserves pod)) ERR-RESERVES-LOW)
    
    (try! (as-contract (stx-transfer? amount tx-sender contract-caller)))
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        (merge pod {
            reserves: (- (get reserves pod) amount),
            last-vitals: block-height
        })
    ))
    )
)

(define-public (emergency-revival (sleeper principal))
    (let (
        (pod (unwrap! (check-vitals sleeper) ERR-POD-MISSING))
        (window-end (+ (get awakening-block pod) (get awakening-window pod)))
        (vitals-gap (- block-height (get last-vitals pod)))
    )
    (asserts! (is-some (get medic pod)) ERR-NO-MEDIC)
    (asserts! (is-eq (some tx-sender) (get medic pod)) ERR-DIAGNOSIS-FAILED)
    (asserts! (is-eq (get medic-status pod) MEDIC-ON-DUTY) ERR-MEDIC-UNAVAILABLE)
    (asserts! (or (>= block-height window-end)
                  (>= vitals-gap (get awakening-window pod))) ERR-STILL-SLEEPING)
    
    (try! (as-contract (stx-transfer? (get reserves pod) tx-sender contract-caller)))
    (ok (map-delete hibernation-pods { sleeper: sleeper }))
    )
)

(define-public (pulse-check)
    (let (
        (pod (unwrap! (check-vitals tx-sender) ERR-POD-MISSING))
    )
    (ok (map-set hibernation-pods
        { sleeper: tx-sender }
        (merge pod { last-vitals: block-height })
    ))
    )
)