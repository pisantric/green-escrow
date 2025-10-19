;; title: green-escrow
;; version: 1.0.0
;; summary: Carbon credit escrow contract for milestone-based releases
;; description: This contract holds carbon credits in escrow and releases them
;;              when project milestones are verified and approved by an arbiter.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ESCROW-NOT-FOUND (err u101))
(define-constant ERR-ESCROW-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-ESCROW-ALREADY-RELEASED (err u105))
(define-constant ERR-ESCROW-ALREADY-REFUNDED (err u106))
(define-constant ERR-MILESTONE-NOT-FOUND (err u107))
(define-constant ERR-MILESTONE-ALREADY-COMPLETED (err u108))
(define-constant ERR-INVALID-MILESTONE (err u109))

;; Data variables
(define-data-var escrow-nonce uint u0)

;; Data maps
;; Main escrow data structure
(define-map escrows
    { escrow-id: uint }
    {
        depositor: principal,
        beneficiary: principal,
        arbiter: principal,
        total-credits: uint,
        released-credits: uint,
        status: (string-ascii 20),
        created-at: uint,
        project-name: (string-ascii 100)
    }
)

;; Milestone tracking for each escrow
(define-map milestones
    { escrow-id: uint, milestone-id: uint }
    {
        description: (string-ascii 200),
        credits-amount: uint,
        completed: bool,
        verified-at: (optional uint)
    }
)

;; Track number of milestones per escrow
(define-map escrow-milestone-count
    { escrow-id: uint }
    { count: uint }
)

;; Public functions

;; Create a new escrow with milestones
(define-public (create-escrow
    (beneficiary principal)
    (arbiter principal)
    (total-credits uint)
    (project-name (string-ascii 100)))
    (let
        (
            (escrow-id (var-get escrow-nonce))
            (depositor tx-sender)
        )
        ;; Validate inputs
        (asserts! (> total-credits u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? escrows { escrow-id: escrow-id })) ERR-ESCROW-ALREADY-EXISTS)

        ;; Create escrow
        (map-set escrows
            { escrow-id: escrow-id }
            {
                depositor: depositor,
                beneficiary: beneficiary,
                arbiter: arbiter,
                total-credits: total-credits,
                released-credits: u0,
                status: "active",
                created-at: stacks-block-height,
                project-name: project-name
            }
        )

        ;; Initialize milestone count
        (map-set escrow-milestone-count
            { escrow-id: escrow-id }
            { count: u0 }
        )

        ;; Increment nonce for next escrow
        (var-set escrow-nonce (+ escrow-id u1))

        (ok escrow-id)
    )
)

;; Add a milestone to an escrow
(define-public (add-milestone
    (escrow-id uint)
    (description (string-ascii 200))
    (credits-amount uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
            (milestone-count-data (unwrap! (map-get? escrow-milestone-count { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
            (milestone-id (get count milestone-count-data))
        )
        ;; Only depositor can add milestones
        (asserts! (is-eq tx-sender (get depositor escrow)) ERR-NOT-AUTHORIZED)
        (asserts! (> credits-amount u0) ERR-INVALID-AMOUNT)

        ;; Ensure total milestone credits don't exceed escrow total
        (asserts! (<= (+ (get released-credits escrow) credits-amount) (get total-credits escrow)) ERR-INVALID-AMOUNT)

        ;; Create milestone
        (map-set milestones
            { escrow-id: escrow-id, milestone-id: milestone-id }
            {
                description: description,
                credits-amount: credits-amount,
                completed: false,
                verified-at: none
            }
        )

        ;; Increment milestone count
        (map-set escrow-milestone-count
            { escrow-id: escrow-id }
            { count: (+ milestone-id u1) }
        )

        (ok milestone-id)
    )
)

;; Arbiter verifies and releases credits for a completed milestone
(define-public (verify-and-release-milestone
    (escrow-id uint)
    (milestone-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
            (milestone (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
        )
        ;; Only arbiter can verify milestones
        (asserts! (is-eq tx-sender (get arbiter escrow)) ERR-NOT-AUTHORIZED)

        ;; Check escrow is active
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-ALREADY-RELEASED)

        ;; Check milestone not already completed
        (asserts! (not (get completed milestone)) ERR-MILESTONE-ALREADY-COMPLETED)

        ;; Mark milestone as completed
        (map-set milestones
            { escrow-id: escrow-id, milestone-id: milestone-id }
            (merge milestone {
                completed: true,
                verified-at: (some stacks-block-height)
            })
        )

        ;; Update released credits in escrow
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow {
                released-credits: (+ (get released-credits escrow) (get credits-amount milestone))
            })
        )

        ;; Check if all credits have been released
        (let
            (
                (new-released (+ (get released-credits escrow) (get credits-amount milestone)))
            )
            (if (is-eq new-released (get total-credits escrow))
                (map-set escrows
                    { escrow-id: escrow-id }
                    (merge escrow {
                        released-credits: new-released,
                        status: "completed"
                    })
                )
                true
            )
        )

        (ok (get credits-amount milestone))
    )
)

;; Depositor can cancel escrow and refund unreleased credits (only if arbiter approves)
(define-public (refund-escrow (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
        )
        ;; Only arbiter can authorize refunds
        (asserts! (is-eq tx-sender (get arbiter escrow)) ERR-NOT-AUTHORIZED)

        ;; Check escrow is active
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-ALREADY-REFUNDED)

        ;; Mark escrow as refunded
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow { status: "refunded" })
        )

        (ok (- (get total-credits escrow) (get released-credits escrow)))
    )
)

;; Read-only functions

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
    (ok (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
)

;; Get milestone details
(define-read-only (get-milestone (escrow-id uint) (milestone-id uint))
    (ok (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
)

;; Get milestone count for an escrow
(define-read-only (get-milestone-count (escrow-id uint))
    (ok (get count (unwrap! (map-get? escrow-milestone-count { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND)))
)

;; Get unreleased credits for an escrow
(define-read-only (get-unreleased-credits (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
        )
        (ok (- (get total-credits escrow) (get released-credits escrow)))
    )
)

;; Get current escrow nonce (total number of escrows created)
(define-read-only (get-escrow-nonce)
    (ok (var-get escrow-nonce))
)

;; Check if milestone is completed
(define-read-only (is-milestone-completed (escrow-id uint) (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
        )
        (ok (get completed milestone))
    )
)
