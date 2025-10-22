;; Fare Verifier Smart Contract
;; Handles fare payment verification and ticket authentication

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-invalid-ticket (err u202))
(define-constant err-already-verified (err u203))
(define-constant err-expired (err u204))
(define-constant err-insufficient-fare (err u205))
(define-constant err-invalid-input (err u206))

;; Data Variables
(define-data-var verification-counter uint u0)
(define-data-var total-fare-collected uint u0)

;; Data Maps
(define-map verifications
  { verification-id: uint }
  {
    ticket-id: uint,
    passenger: principal,
    verifier: principal,
    verification-time: uint,
    route: (string-ascii 50),
    zone: uint,
    fare-amount: uint,
    status: (string-ascii 20)
  }
)

(define-map ticket-verifications
  { ticket-id: uint, index: uint }
  { verification-id: uint }
)

(define-map ticket-verification-count
  { ticket-id: uint }
  { count: uint }
)

(define-map passenger-verification-history
  { passenger: principal, index: uint }
  { verification-id: uint }
)

(define-map passenger-verification-count
  { passenger: principal }
  { total: uint, successful: uint, failed: uint }
)

(define-map fare-payment-records
  { payment-id: uint }
  {
    ticket-id: uint,
    payer: principal,
    amount: uint,
    payment-time: uint,
    zone: uint,
    status: (string-ascii 20)
  }
)

(define-map authorized-verifiers
  { verifier: principal }
  { authorized: bool, station: (string-ascii 50) }
)

(define-map route-fare-rules
  { route: (string-ascii 50), zone: uint }
  { base-fare: uint, peak-multiplier: uint }
)

;; Private Functions
(define-private (get-ticket-verification-count-value (ticket-id uint))
  (default-to u0 (get count (map-get? ticket-verification-count { ticket-id: ticket-id })))
)

(define-private (get-passenger-verification-counts (passenger principal))
  (default-to
    { total: u0, successful: u0, failed: u0 }
    (map-get? passenger-verification-count { passenger: passenger })
  )
)

(define-private (is-peak-hours)
  ;; Simplified: blocks 70-90 and 160-180 of each "day" (144 blocks)
  (let ((block-mod (mod stacks-block-height u144)))
    (or
      (and (>= block-mod u70) (<= block-mod u90))
      (and (>= block-mod u160) (<= block-mod u180))
    )
  )
)

(define-private (calculate-fare (base-fare uint) (zone uint))
  (let
    (
      (zone-multiplier zone)
      (peak-multiplier (if (is-peak-hours) u150 u100)) ;; 1.5x during peak
    )
    (/ (* (* base-fare zone-multiplier) peak-multiplier) u100)
  )
)

;; Read-Only Functions
(define-read-only (get-verification (verification-id uint))
  (map-get? verifications { verification-id: verification-id })
)

(define-read-only (get-verification-status (verification-id uint))
  (match (get-verification verification-id)
    verification (ok (get status verification))
    err-not-found
  )
)

(define-read-only (get-ticket-verification (ticket-id uint) (index uint))
  (match (map-get? ticket-verifications { ticket-id: ticket-id, index: index })
    ver-ref (get-verification (get verification-id ver-ref))
    none
  )
)

(define-read-only (get-ticket-verification-count-info (ticket-id uint))
  (ok (get-ticket-verification-count-value ticket-id))
)

(define-read-only (get-passenger-stats (passenger principal))
  (ok (get-passenger-verification-counts passenger))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers { verifier: verifier })
    auth-info (ok (get authorized auth-info))
    (ok false)
  )
)

(define-read-only (get-fare-payment (payment-id uint))
  (map-get? fare-payment-records { payment-id: payment-id })
)

(define-read-only (get-route-fare-rule (route (string-ascii 50)) (zone uint))
  (ok (default-to
    { base-fare: u0, peak-multiplier: u100 }
    (map-get? route-fare-rules { route: route, zone: zone })
  ))
)

(define-read-only (calculate-expected-fare (route (string-ascii 50)) (zone uint))
  (match (map-get? route-fare-rules { route: route, zone: zone })
    rule (ok (calculate-fare (get base-fare rule) zone))
    err-not-found
  )
)

(define-read-only (get-total-fare-collected)
  (ok (var-get total-fare-collected))
)

(define-read-only (get-verification-counter)
  (var-get verification-counter)
)

;; Public Functions - Admin Only
(define-public (authorize-verifier (verifier principal) (station (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: true, station: station }
    )
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (map-delete authorized-verifiers { verifier: verifier })
    (ok true)
  )
)

(define-public (set-route-fare-rule
  (route (string-ascii 50))
  (zone uint)
  (base-fare uint)
  (peak-multiplier uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> base-fare u0) err-invalid-input)
    (map-set route-fare-rules
      { route: route, zone: zone }
      { base-fare: base-fare, peak-multiplier: peak-multiplier }
    )
    (ok true)
  )
)

;; Public Functions - Verifiers
(define-public (verify-ticket-authenticity
  (ticket-id uint)
  (passenger principal)
  (route (string-ascii 50))
  (zone uint)
  (fare-amount uint)
)
  (let
    (
      (new-verification-id (+ (var-get verification-counter) u1))
      (ticket-ver-count (get-ticket-verification-count-value ticket-id))
      (passenger-stats (get-passenger-verification-counts passenger))
      (auth-check (unwrap! (map-get? authorized-verifiers { verifier: tx-sender }) err-unauthorized))
    )
    ;; Check verifier authorization
    (asserts! (get authorized auth-check) err-unauthorized)

    ;; Validate inputs
    (asserts! (> (len route) u0) err-invalid-input)
    (asserts! (> zone u0) err-invalid-input)

    ;; Create verification record
    (map-set verifications
      { verification-id: new-verification-id }
      {
        ticket-id: ticket-id,
        passenger: passenger,
        verifier: tx-sender,
        verification-time: stacks-block-height,
        route: route,
        zone: zone,
        fare-amount: fare-amount,
        status: "verified"
      }
    )

    ;; Add to ticket verification history
    (map-set ticket-verifications
      { ticket-id: ticket-id, index: ticket-ver-count }
      { verification-id: new-verification-id }
    )

    ;; Update ticket verification count
    (map-set ticket-verification-count
      { ticket-id: ticket-id }
      { count: (+ ticket-ver-count u1) }
    )

    ;; Update passenger stats
    (map-set passenger-verification-count
      { passenger: passenger }
      {
        total: (+ (get total passenger-stats) u1),
        successful: (+ (get successful passenger-stats) u1),
        failed: (get failed passenger-stats)
      }
    )

    ;; Update fare collected
    (var-set total-fare-collected (+ (var-get total-fare-collected) fare-amount))

    ;; Increment counter
    (var-set verification-counter new-verification-id)

    (ok new-verification-id)
  )
)

(define-public (reject-ticket
  (ticket-id uint)
  (passenger principal)
  (reason (string-ascii 100))
)
  (let
    (
      (new-verification-id (+ (var-get verification-counter) u1))
      (passenger-stats (get-passenger-verification-counts passenger))
      (auth-check (unwrap! (map-get? authorized-verifiers { verifier: tx-sender }) err-unauthorized))
    )
    ;; Check verifier authorization
    (asserts! (get authorized auth-check) err-unauthorized)

    ;; Create rejection record
    (map-set verifications
      { verification-id: new-verification-id }
      {
        ticket-id: ticket-id,
        passenger: passenger,
        verifier: tx-sender,
        verification-time: stacks-block-height,
        route: "",
        zone: u0,
        fare-amount: u0,
        status: "rejected"
      }
    )

    ;; Update passenger stats
    (map-set passenger-verification-count
      { passenger: passenger }
      {
        total: (+ (get total passenger-stats) u1),
        successful: (get successful passenger-stats),
        failed: (+ (get failed passenger-stats) u1)
      }
    )

    ;; Increment counter
    (var-set verification-counter new-verification-id)

    (ok new-verification-id)
  )
)

;; Public Functions - Fare Validation
(define-public (validate-fare-payment
  (ticket-id uint)
  (zone uint)
  (amount-paid uint)
)
  (let
    (
      (payment-id (var-get verification-counter))
    )
    ;; Validate payment amount (simplified - should check against fare rules)
    (asserts! (> amount-paid u0) err-insufficient-fare)

    ;; Record payment
    (map-set fare-payment-records
      { payment-id: payment-id }
      {
        ticket-id: ticket-id,
        payer: tx-sender,
        amount: amount-paid,
        payment-time: stacks-block-height,
        zone: zone,
        status: "completed"
      }
    )

    (ok payment-id)
  )
)

(define-public (record-fare-evasion (passenger principal) (details (string-ascii 100)))
  (let
    (
      (passenger-stats (get-passenger-verification-counts passenger))
      (auth-check (unwrap! (map-get? authorized-verifiers { verifier: tx-sender }) err-unauthorized))
    )
    ;; Check verifier authorization
    (asserts! (get authorized auth-check) err-unauthorized)

    ;; Update passenger failed count
    (map-set passenger-verification-count
      { passenger: passenger }
      {
        total: (+ (get total passenger-stats) u1),
        successful: (get successful passenger-stats),
        failed: (+ (get failed passenger-stats) u1)
      }
    )

    (ok true)
  )
)

;; title: fare-verifier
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

