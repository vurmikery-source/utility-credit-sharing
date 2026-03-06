;; Utility Credit Sharing Platform
;; A decentralized system for neighbors to share prepaid electricity and water credits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-utility-type (err u105))
(define-constant err-listing-not-found (err u106))
(define-constant err-not-listing-owner (err u107))
(define-constant err-cannot-accept-own-listing (err u108))
(define-constant err-request-not-found (err u109))
(define-constant err-not-request-owner (err u110))
(define-constant err-request-already-processed (err u111))
(define-constant err-cannot-request-from-self (err u112))
(define-constant err-transfer-not-found (err u113))

;; Utility type constants
(define-constant utility-electricity u1)
(define-constant utility-water u2)

;; Request status constants
(define-constant status-pending u1)
(define-constant status-approved u2)
(define-constant status-denied u3)

;; Data Variables
(define-data-var listing-nonce uint u0)
(define-data-var request-nonce uint u0)
(define-data-var transfer-nonce uint u0)

;; Data Maps

;; Household registry with credit balances
(define-map households
  principal
  {
    registered: bool,
    electricity-credits: uint,
    water-credits: uint,
    total-sent: uint,
    total-received: uint,
    registration-block: uint
  }
)

;; Credit listings for marketplace
(define-map listings
  uint
  {
    owner: principal,
    utility-type: uint,
    amount: uint,
    price-per-unit: uint,
    active: bool,
    created-at: uint
  }
)

;; Credit requests between households
(define-map requests
  uint
  {
    requester: principal,
    from-household: principal,
    utility-type: uint,
    amount: uint,
    status: uint,
    created-at: uint,
    processed-at: (optional uint)
  }
)

;; Transfer history
(define-map transfers
  uint
  {
    from: principal,
    to: principal,
    utility-type: uint,
    amount: uint,
    transfer-type: (string-ascii 20),
    timestamp: uint
  }
)

;; Private Functions

(define-private (is-valid-utility-type (utility-type uint))
  (or (is-eq utility-type utility-electricity)
      (is-eq utility-type utility-water))
)

(define-private (get-household-credit-balance (household principal) (utility-type uint))
  (let ((household-data (unwrap! (map-get? households household) u0)))
    (if (is-eq utility-type utility-electricity)
      (get electricity-credits household-data)
      (if (is-eq utility-type utility-water)
        (get water-credits household-data)
        u0
      )
    )
  )
)

(define-private (update-household-credits (household principal) (utility-type uint) (new-balance uint))
  (let ((household-data (unwrap! (map-get? households household) false)))
    (if (is-eq utility-type utility-electricity)
      (map-set households household (merge household-data { electricity-credits: new-balance }))
      (if (is-eq utility-type utility-water)
        (map-set households household (merge household-data { water-credits: new-balance }))
        false
      )
    )
  )
)

(define-private (record-transfer (from principal) (to principal) (utility-type uint) (amount uint) (transfer-type (string-ascii 20)))
  (let ((transfer-id (var-get transfer-nonce)))
    (map-set transfers transfer-id {
      from: from,
      to: to,
      utility-type: utility-type,
      amount: amount,
      transfer-type: transfer-type,
      timestamp: burn-block-height
    })
    (var-set transfer-nonce (+ transfer-id u1))
    true
  )
)

;; Public Functions

;; Register a new household
(define-public (register-household)
  (let ((household tx-sender))
    (asserts! (is-none (map-get? households household)) err-already-registered)
    (map-set households household {
      registered: true,
      electricity-credits: u0,
      water-credits: u0,
      total-sent: u0,
      total-received: u0,
      registration-block: burn-block-height
    })
    (ok true)
  )
)

;; Add prepaid credits to household account
(define-public (add-credits (utility-type uint) (amount uint))
  (let (
    (household tx-sender)
    (household-data (unwrap! (map-get? households household) err-not-registered))
    (current-balance (get-household-credit-balance household utility-type))
  )
    (asserts! (is-valid-utility-type utility-type) err-invalid-utility-type)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (update-household-credits household utility-type (+ current-balance amount)) (err u500))
    (ok true)
  )
)

;; Transfer credits directly to another household
(define-public (transfer-credits (to principal) (utility-type uint) (amount uint))
  (let (
    (from tx-sender)
    (from-balance (get-household-credit-balance from utility-type))
    (to-balance (get-household-credit-balance to utility-type))
    (from-data (unwrap! (map-get? households from) err-not-registered))
    (to-data (unwrap! (map-get? households to) err-not-registered))
  )
    (asserts! (is-valid-utility-type utility-type) err-invalid-utility-type)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= from-balance amount) err-insufficient-balance)
    (asserts! (not (is-eq from to)) err-cannot-request-from-self)
    
    ;; Update balances
    (asserts! (update-household-credits from utility-type (- from-balance amount)) (err u500))
    (asserts! (update-household-credits to utility-type (+ to-balance amount)) (err u500))
    
    ;; Update transfer statistics
    (map-set households from (merge from-data { total-sent: (+ (get total-sent from-data) amount) }))
    (map-set households to (merge to-data { total-received: (+ (get total-received to-data) amount) }))
    
    ;; Record transfer
    (record-transfer from to utility-type amount "direct")
    (ok true)
  )
)

;; List credits on the marketplace
(define-public (list-credits (utility-type uint) (amount uint) (price-per-unit uint))
  (let (
    (household tx-sender)
    (listing-id (var-get listing-nonce))
    (current-balance (get-household-credit-balance household utility-type))
  )
    (asserts! (is-valid-utility-type utility-type) err-invalid-utility-type)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> price-per-unit u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (unwrap! (map-get? households household) err-not-registered)
    
    (map-set listings listing-id {
      owner: household,
      utility-type: utility-type,
      amount: amount,
      price-per-unit: price-per-unit,
      active: true,
      created-at: burn-block-height
    })
    (var-set listing-nonce (+ listing-id u1))
    (ok listing-id)
  )
)

;; Remove a listing from the marketplace
(define-public (remove-listing (listing-id uint))
  (let ((listing (unwrap! (map-get? listings listing-id) err-listing-not-found)))
    (asserts! (is-eq (get owner listing) tx-sender) err-not-listing-owner)
    (asserts! (get active listing) err-listing-not-found)
    (map-set listings listing-id (merge listing { active: false }))
    (ok true)
  )
)

;; Accept a listing and transfer credits
(define-public (accept-listing (listing-id uint))
  (let (
    (listing (unwrap! (map-get? listings listing-id) err-listing-not-found))
    (buyer tx-sender)
    (seller (get owner listing))
    (utility-type (get utility-type listing))
    (amount (get amount listing))
    (seller-balance (get-household-credit-balance seller utility-type))
    (buyer-balance (get-household-credit-balance buyer utility-type))
    (seller-data (unwrap! (map-get? households seller) err-not-registered))
    (buyer-data (unwrap! (map-get? households buyer) err-not-registered))
  )
    (asserts! (get active listing) err-listing-not-found)
    (asserts! (not (is-eq buyer seller)) err-cannot-accept-own-listing)
    (asserts! (>= seller-balance amount) err-insufficient-balance)
    
    ;; Update balances
    (asserts! (update-household-credits seller utility-type (- seller-balance amount)) (err u500))
    (asserts! (update-household-credits buyer utility-type (+ buyer-balance amount)) (err u500))
    
    ;; Update transfer statistics
    (map-set households seller (merge seller-data { total-sent: (+ (get total-sent seller-data) amount) }))
    (map-set households buyer (merge buyer-data { total-received: (+ (get total-received buyer-data) amount) }))
    
    ;; Deactivate listing
    (map-set listings listing-id (merge listing { active: false }))
    
    ;; Record transfer
    (record-transfer seller buyer utility-type amount "marketplace")
    (ok true)
  )
)

;; Request credits from another household
(define-public (request-credits (from-household principal) (utility-type uint) (amount uint))
  (let (
    (requester tx-sender)
    (request-id (var-get request-nonce))
  )
    (asserts! (is-valid-utility-type utility-type) err-invalid-utility-type)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-eq requester from-household)) err-cannot-request-from-self)
    (unwrap! (map-get? households requester) err-not-registered)
    (unwrap! (map-get? households from-household) err-not-registered)
    
    (map-set requests request-id {
      requester: requester,
      from-household: from-household,
      utility-type: utility-type,
      amount: amount,
      status: status-pending,
      created-at: burn-block-height,
      processed-at: none
    })
    (var-set request-nonce (+ request-id u1))
    (ok request-id)
  )
)

;; Approve a credit request
(define-public (approve-request (request-id uint))
  (let (
    (request (unwrap! (map-get? requests request-id) err-request-not-found))
    (from-household tx-sender)
    (requester (get requester request))
    (utility-type (get utility-type request))
    (amount (get amount request))
    (from-balance (get-household-credit-balance from-household utility-type))
    (to-balance (get-household-credit-balance requester utility-type))
    (from-data (unwrap! (map-get? households from-household) err-not-registered))
    (to-data (unwrap! (map-get? households requester) err-not-registered))
  )
    (asserts! (is-eq from-household (get from-household request)) err-not-request-owner)
    (asserts! (is-eq (get status request) status-pending) err-request-already-processed)
    (asserts! (>= from-balance amount) err-insufficient-balance)
    
    ;; Update balances
    (asserts! (update-household-credits from-household utility-type (- from-balance amount)) (err u500))
    (asserts! (update-household-credits requester utility-type (+ to-balance amount)) (err u500))
    
    ;; Update transfer statistics
    (map-set households from-household (merge from-data { total-sent: (+ (get total-sent from-data) amount) }))
    (map-set households requester (merge to-data { total-received: (+ (get total-received to-data) amount) }))
    
    ;; Update request status
    (map-set requests request-id (merge request {
      status: status-approved,
      processed-at: (some burn-block-height)
    }))
    
    ;; Record transfer
    (record-transfer from-household requester utility-type amount "request")
    (ok true)
  )
)

;; Deny a credit request
(define-public (deny-request (request-id uint))
  (let ((request (unwrap! (map-get? requests request-id) err-request-not-found)))
    (asserts! (is-eq tx-sender (get from-household request)) err-not-request-owner)
    (asserts! (is-eq (get status request) status-pending) err-request-already-processed)
    (map-set requests request-id (merge request {
      status: status-denied,
      processed-at: (some burn-block-height)
    }))
    (ok true)
  )
)

;; Deduct credits for actual utility consumption
(define-public (deduct-credits (utility-type uint) (amount uint))
  (let (
    (household tx-sender)
    (current-balance (get-household-credit-balance household utility-type))
  )
    (asserts! (is-valid-utility-type utility-type) err-invalid-utility-type)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (unwrap! (map-get? households household) err-not-registered)
    (asserts! (update-household-credits household utility-type (- current-balance amount)) (err u500))
    (ok true)
  )
)

;; Read-Only Functions

;; Get household information
(define-read-only (get-household-info (household principal))
  (ok (unwrap! (map-get? households household) err-not-registered))
)

;; Get household balance for specific utility type
(define-read-only (get-household-balance (household principal) (utility-type uint))
  (ok (get-household-credit-balance household utility-type))
)

;; Get listing details
(define-read-only (get-listing (listing-id uint))
  (ok (unwrap! (map-get? listings listing-id) err-listing-not-found))
)

;; Get request details
(define-read-only (get-request (request-id uint))
  (ok (unwrap! (map-get? requests request-id) err-request-not-found))
)

;; Get transfer history
(define-read-only (get-transfer-history (transfer-id uint))
  (ok (unwrap! (map-get? transfers transfer-id) err-transfer-not-found))
)

;; Get current listing nonce
(define-read-only (get-listing-nonce)
  (ok (var-get listing-nonce))
)

;; Get current request nonce
(define-read-only (get-request-nonce)
  (ok (var-get request-nonce))
)

;; Get current transfer nonce
(define-read-only (get-transfer-nonce)
  (ok (var-get transfer-nonce))
)

;; Check if household is registered
(define-read-only (is-household-registered (household principal))
  (ok (is-some (map-get? households household)))
)

;; Get utility type constants for reference
(define-read-only (get-utility-types)
  (ok { electricity: utility-electricity, water: utility-water })
)

;; Get request status constants for reference
(define-read-only (get-request-statuses)
  (ok { pending: status-pending, approved: status-approved, denied: status-denied })
)

;; title: utility-credit-sharing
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

