;; Ticket Registry Smart Contract
;; Digital ticketing system for public transportation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-ticket-expired (err u104))
(define-constant err-ticket-used (err u105))
(define-constant err-insufficient-payment (err u106))

;; Ticket types with duration in blocks (10 min blocks)
(define-constant single-ride-duration u6)     ;; ~1 hour
(define-constant daily-pass-duration u144)    ;; ~24 hours
(define-constant weekly-pass-duration u1008)  ;; ~7 days
(define-constant monthly-pass-duration u4320) ;; ~30 days

;; Data Variables
(define-data-var ticket-counter uint u0)
(define-data-var operator-address principal tx-sender)

;; Data Maps
(define-map tickets
  { ticket-id: uint }
  {
    owner: principal,
    ticket-type: (string-ascii 20),
    purchase-time: uint,
    expiry-time: uint,
    route: (string-ascii 50),
    zone: uint,
    fare-paid: uint,
    status: (string-ascii 20),
    validation-count: uint,
    last-validation: uint
  }
)

(define-map user-tickets
  { user: principal, index: uint }
  { ticket-id: uint }
)

(define-map user-ticket-count
  { user: principal }
  { count: uint }
)

(define-map fare-prices
  { ticket-type: (string-ascii 20), zone: uint }
  { price: uint }
)

(define-map route-zones
  { route: (string-ascii 50) }
  { zone: uint }
)

(define-map active-tickets
  { owner: principal }
  { ticket-id: uint, expiry: uint }
)

;; Private Functions
(define-private (get-ticket-duration (ticket-type (string-ascii 20)))
  (if (is-eq ticket-type "single")
    single-ride-duration
    (if (is-eq ticket-type "daily")
      daily-pass-duration
      (if (is-eq ticket-type "weekly")
        weekly-pass-duration
        monthly-pass-duration
      )
    )
  )
)

(define-private (is-valid-ticket-type (ticket-type (string-ascii 20)))
  (or
    (is-eq ticket-type "single")
    (or
      (is-eq ticket-type "daily")
      (or
        (is-eq ticket-type "weekly")
        (is-eq ticket-type "monthly")
      )
    )
  )
)

(define-private (get-user-ticket-count-value (user principal))
  (default-to u0 (get count (map-get? user-ticket-count { user: user })))
)

;; Read-Only Functions
(define-read-only (get-ticket (ticket-id uint))
  (map-get? tickets { ticket-id: ticket-id })
)

(define-read-only (get-ticket-status (ticket-id uint))
  (match (get-ticket ticket-id)
    ticket (ok (get status ticket))
    err-not-found
  )
)

(define-read-only (is-ticket-valid (ticket-id uint))
  (match (get-ticket ticket-id)
    ticket
      (if (> stacks-block-height (get expiry-time ticket))
        (ok false)
        (if (is-eq (get status ticket) "active")
          (ok true)
          (ok false)
        )
      )
    err-not-found
  )
)

(define-read-only (get-user-ticket (user principal) (index uint))
  (match (map-get? user-tickets { user: user, index: index })
    ticket-ref (get-ticket (get ticket-id ticket-ref))
    none
  )
)

(define-read-only (get-user-ticket-count (user principal))
  (ok (get-user-ticket-count-value user))
)

(define-read-only (get-fare-price (ticket-type (string-ascii 20)) (zone uint))
  (ok (default-to { price: u0 } (map-get? fare-prices { ticket-type: ticket-type, zone: zone })))
)

(define-read-only (get-route-zone (route (string-ascii 50)))
  (ok (default-to { zone: u1 } (map-get? route-zones { route: route })))
)

(define-read-only (get-active-ticket (owner principal))
  (map-get? active-tickets { owner: owner })
)

(define-read-only (get-ticket-counter)
  (var-get ticket-counter)
)

;; Public Functions - Operator Only
(define-public (set-fare-price (ticket-type (string-ascii 20)) (zone uint) (price uint))
  (begin
    (asserts! (is-eq tx-sender (var-get operator-address)) err-owner-only)
    (asserts! (is-valid-ticket-type ticket-type) err-invalid-input)
    (map-set fare-prices
      { ticket-type: ticket-type, zone: zone }
      { price: price }
    )
    (ok true)
  )
)

(define-public (set-route-zone (route (string-ascii 50)) (zone uint))
  (begin
    (asserts! (is-eq tx-sender (var-get operator-address)) err-owner-only)
    (asserts! (> zone u0) err-invalid-input)
    (map-set route-zones
      { route: route }
      { zone: zone }
    )
    (ok true)
  )
)

(define-public (update-operator (new-operator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get operator-address)) err-owner-only)
    (var-set operator-address new-operator)
    (ok true)
  )
)

;; Public Functions - Users
(define-public (purchase-ticket
  (ticket-type (string-ascii 20))
  (route (string-ascii 50))
  (zone uint)
  (payment uint)
)
  (let
    (
      (new-ticket-id (+ (var-get ticket-counter) u1))
      (purchase-time stacks-block-height)
      (duration (get-ticket-duration ticket-type))
      (expiry-time (+ purchase-time duration))
      (user-count (get-user-ticket-count-value tx-sender))
      (fare-price (unwrap! (get price (map-get? fare-prices { ticket-type: ticket-type, zone: zone })) err-not-found))
    )
    ;; Validations
    (asserts! (is-valid-ticket-type ticket-type) err-invalid-input)
    (asserts! (>= payment fare-price) err-insufficient-payment)
    (asserts! (> (len route) u0) err-invalid-input)
    (asserts! (> zone u0) err-invalid-input)

    ;; Create ticket
    (map-set tickets
      { ticket-id: new-ticket-id }
      {
        owner: tx-sender,
        ticket-type: ticket-type,
        purchase-time: purchase-time,
        expiry-time: expiry-time,
        route: route,
        zone: zone,
        fare-paid: payment,
        status: "active",
        validation-count: u0,
        last-validation: u0
      }
    )

    ;; Add to user tickets
    (map-set user-tickets
      { user: tx-sender, index: user-count }
      { ticket-id: new-ticket-id }
    )

    ;; Update user ticket count
    (map-set user-ticket-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )

    ;; Set as active ticket
    (map-set active-tickets
      { owner: tx-sender }
      { ticket-id: new-ticket-id, expiry: expiry-time }
    )

    ;; Increment counter
    (var-set ticket-counter new-ticket-id)

    (ok new-ticket-id)
  )
)

(define-public (validate-ticket (ticket-id uint))
  (let
    (
      (ticket (unwrap! (get-ticket ticket-id) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner ticket) tx-sender) err-unauthorized)

    ;; Check expiry
    (asserts! (<= stacks-block-height (get expiry-time ticket)) err-ticket-expired)

    ;; Check status
    (asserts! (is-eq (get status ticket) "active") err-ticket-used)

    ;; Update ticket with validation
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket {
        validation-count: (+ (get validation-count ticket) u1),
        last-validation: stacks-block-height
      })
    )

    (ok true)
  )
)

(define-public (use-single-ticket (ticket-id uint))
  (let
    (
      (ticket (unwrap! (get-ticket ticket-id) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner ticket) tx-sender) err-unauthorized)

    ;; Check if single ride
    (asserts! (is-eq (get ticket-type ticket) "single") err-invalid-input)

    ;; Check expiry
    (asserts! (<= stacks-block-height (get expiry-time ticket)) err-ticket-expired)

    ;; Check status
    (asserts! (is-eq (get status ticket) "active") err-ticket-used)

    ;; Mark as used
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket {
        status: "used",
        validation-count: (+ (get validation-count ticket) u1),
        last-validation: stacks-block-height
      })
    )

    ;; Remove from active tickets
    (map-delete active-tickets { owner: tx-sender })

    (ok true)
  )
)

(define-public (expire-ticket (ticket-id uint))
  (let
    (
      (ticket (unwrap! (get-ticket ticket-id) err-not-found))
    )
    ;; Check if expired
    (asserts! (> stacks-block-height (get expiry-time ticket)) err-invalid-input)

    ;; Update status
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket { status: "expired" })
    )

    (ok true)
  )
)

(define-public (transfer-ticket (ticket-id uint) (recipient principal))
  (let
    (
      (ticket (unwrap! (get-ticket ticket-id) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner ticket) tx-sender) err-unauthorized)

    ;; Check validity
    (asserts! (<= stacks-block-height (get expiry-time ticket)) err-ticket-expired)
    (asserts! (is-eq (get status ticket) "active") err-ticket-used)

    ;; Transfer ownership
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket { owner: recipient })
    )

    ;; Update active tickets
    (map-delete active-tickets { owner: tx-sender })
    (map-set active-tickets
      { owner: recipient }
      { ticket-id: ticket-id, expiry: (get expiry-time ticket) }
    )

    (ok true)
  )
)

;; title: ticket-registry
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

