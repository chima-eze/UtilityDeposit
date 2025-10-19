;; title: UtilityDeposit
;; version: 1.0.0
;; summary: Multi-signature wallet for utility security deposits
;; description: A smart contract that manages utility security deposits requiring
;;              approval from both the customer and utility company before withdrawals

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEPOSIT-NOT-FOUND (err u101))
(define-constant ERR-DEPOSIT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-APPROVED (err u104))
(define-constant ERR-NOT-APPROVED (err u105))
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-DEPOSIT-ALREADY-WITHDRAWN (err u107))

;; Data maps
(define-map deposits
    { deposit-id: uint }
    {
        customer: principal,
        utility: principal,
        amount: uint,
        customer-approved: bool,
        utility-approved: bool,
        withdrawn: bool,
        created-at: uint
    }
)

;; Data vars
(define-data-var deposit-counter uint u0)

;; Read-only functions

;; Get deposit details by ID
(define-read-only (get-deposit (deposit-id uint))
    (map-get? deposits { deposit-id: deposit-id })
)

;; Check if a deposit exists
(define-read-only (deposit-exists (deposit-id uint))
    (is-some (map-get? deposits { deposit-id: deposit-id }))
)

;; Get the current deposit counter
(define-read-only (get-deposit-counter)
    (ok (var-get deposit-counter))
)

;; Check if both parties have approved withdrawal
(define-read-only (is-fully-approved (deposit-id uint))
    (match (map-get? deposits { deposit-id: deposit-id })
        deposit-data (ok (and
            (get customer-approved deposit-data)
            (get utility-approved deposit-data)
        ))
        ERR-DEPOSIT-NOT-FOUND
    )
)

;; Public functions

;; Create a new deposit
;; The customer creates the deposit and specifies the utility company
(define-public (create-deposit (utility principal) (amount uint))
    (let
        (
            (new-deposit-id (+ (var-get deposit-counter) u1))
            (customer tx-sender)
        )
        ;; Validate amount
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Validate utility is different from customer
        (asserts! (not (is-eq customer utility)) ERR-NOT-AUTHORIZED)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Create deposit record
        (map-set deposits
            { deposit-id: new-deposit-id }
            {
                customer: customer,
                utility: utility,
                amount: amount,
                customer-approved: false,
                utility-approved: false,
                withdrawn: false,
                created-at: stacks-block-height
            }
        )

        ;; Increment counter
        (var-set deposit-counter new-deposit-id)

        (ok new-deposit-id)
    )
)

;; Customer approves withdrawal
(define-public (customer-approve-withdrawal (deposit-id uint))
    (let
        (
            (deposit-data (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-DEPOSIT-NOT-FOUND))
        )
        ;; Verify sender is the customer
        (asserts! (is-eq tx-sender (get customer deposit-data)) ERR-NOT-AUTHORIZED)

        ;; Verify not already withdrawn
        (asserts! (not (get withdrawn deposit-data)) ERR-DEPOSIT-ALREADY-WITHDRAWN)

        ;; Verify not already approved by customer
        (asserts! (not (get customer-approved deposit-data)) ERR-ALREADY-APPROVED)

        ;; Update approval status
        (map-set deposits
            { deposit-id: deposit-id }
            (merge deposit-data { customer-approved: true })
        )

        (ok true)
    )
)

;; Utility approves withdrawal
(define-public (utility-approve-withdrawal (deposit-id uint))
    (let
        (
            (deposit-data (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-DEPOSIT-NOT-FOUND))
        )
        ;; Verify sender is the utility
        (asserts! (is-eq tx-sender (get utility deposit-data)) ERR-NOT-AUTHORIZED)

        ;; Verify not already withdrawn
        (asserts! (not (get withdrawn deposit-data)) ERR-DEPOSIT-ALREADY-WITHDRAWN)

        ;; Verify not already approved by utility
        (asserts! (not (get utility-approved deposit-data)) ERR-ALREADY-APPROVED)

        ;; Update approval status
        (map-set deposits
            { deposit-id: deposit-id }
            (merge deposit-data { utility-approved: true })
        )

        (ok true)
    )
)

;; Customer revokes their approval
(define-public (customer-revoke-approval (deposit-id uint))
    (let
        (
            (deposit-data (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-DEPOSIT-NOT-FOUND))
        )
        ;; Verify sender is the customer
        (asserts! (is-eq tx-sender (get customer deposit-data)) ERR-NOT-AUTHORIZED)

        ;; Verify not already withdrawn
        (asserts! (not (get withdrawn deposit-data)) ERR-DEPOSIT-ALREADY-WITHDRAWN)

        ;; Verify currently approved by customer
        (asserts! (get customer-approved deposit-data) ERR-NOT-APPROVED)

        ;; Update approval status
        (map-set deposits
            { deposit-id: deposit-id }
            (merge deposit-data { customer-approved: false })
        )

        (ok true)
    )
)

;; Utility revokes their approval
(define-public (utility-revoke-approval (deposit-id uint))
    (let
        (
            (deposit-data (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-DEPOSIT-NOT-FOUND))
        )
        ;; Verify sender is the utility
        (asserts! (is-eq tx-sender (get utility deposit-data)) ERR-NOT-AUTHORIZED)

        ;; Verify not already withdrawn
        (asserts! (not (get withdrawn deposit-data)) ERR-DEPOSIT-ALREADY-WITHDRAWN)

        ;; Verify currently approved by utility
        (asserts! (get utility-approved deposit-data) ERR-NOT-APPROVED)

        ;; Update approval status
        (map-set deposits
            { deposit-id: deposit-id }
            (merge deposit-data { utility-approved: false })
        )

        (ok true)
    )
)

;; Withdraw deposit (requires both approvals)
;; Either party can execute the withdrawal once both have approved
(define-public (withdraw-deposit (deposit-id uint))
    (let
        (
            (deposit-data (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-DEPOSIT-NOT-FOUND))
            (amount (get amount deposit-data))
            (customer (get customer deposit-data))
        )
        ;; Verify caller is either customer or utility
        (asserts!
            (or
                (is-eq tx-sender (get customer deposit-data))
                (is-eq tx-sender (get utility deposit-data))
            )
            ERR-NOT-AUTHORIZED
        )

        ;; Verify not already withdrawn
        (asserts! (not (get withdrawn deposit-data)) ERR-DEPOSIT-ALREADY-WITHDRAWN)

        ;; Verify both parties have approved
        (asserts! (get customer-approved deposit-data) ERR-NOT-APPROVED)
        (asserts! (get utility-approved deposit-data) ERR-NOT-APPROVED)

        ;; Transfer funds back to customer
        (try! (as-contract (stx-transfer? amount tx-sender customer)))

        ;; Mark as withdrawn
        (map-set deposits
            { deposit-id: deposit-id }
            (merge deposit-data { withdrawn: true })
        )

        (ok true)
    )
)
