;; Commercial Fishing License Management Contract
;; Manages fishing permits, quotas, and license compliance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LICENSE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-LICENSE-TYPE (err u102))
(define-constant ERR-QUOTA-EXCEEDED (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-LICENSE-SUSPENDED (err u105))

;; Data Variables
(define-data-var next-license-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps
(define-map licenses
  { license-id: uint }
  {
    holder: principal,
    license-type: (string-ascii 20),
    quota-limit: uint,
    quota-used: uint,
    issue-date: uint,
    expiry-date: uint,
    status: (string-ascii 10),
    fee-paid: uint
  }
)

(define-map license-holders
  { holder: principal }
  { license-ids: (list 10 uint) }
)

(define-map license-types
  { type-name: (string-ascii 20) }
  {
    base-fee: uint,
    max-quota: uint,
    validity-period: uint,
    active: bool
  }
)

;; Initialize license types
(map-set license-types
  { type-name: "commercial" }
  { base-fee: u1000, max-quota: u10000, validity-period: u365, active: true }
)

(map-set license-types
  { type-name: "recreational" }
  { base-fee: u100, max-quota: u100, validity-period: u365, active: true }
)

(map-set license-types
  { type-name: "charter" }
  { base-fee: u500, max-quota: u1000, validity-period: u365, active: true }
)

;; Public Functions

;; Issue a new fishing license
(define-public (issue-license (holder principal) (license-type (string-ascii 20)) (quota-limit uint) (validity-days uint))
  (let (
    (license-id (var-get next-license-id))
    (current-block-height block-height)
    (expiry-date (+ current-block-height validity-days))
    (type-info (unwrap! (map-get? license-types { type-name: license-type }) ERR-INVALID-LICENSE-TYPE))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (<= quota-limit (get max-quota type-info)) ERR-QUOTA-EXCEEDED)

    ;; Create license record
    (map-set licenses
      { license-id: license-id }
      {
        holder: holder,
        license-type: license-type,
        quota-limit: quota-limit,
        quota-used: u0,
        issue-date: current-block-height,
        expiry-date: expiry-date,
        status: "active",
        fee-paid: (get base-fee type-info)
      }
    )

    ;; Update holder's license list
    (let (
      (current-licenses (default-to (list) (get license-ids (map-get? license-holders { holder: holder }))))
    )
      (map-set license-holders
        { holder: holder }
        { license-ids: (unwrap! (as-max-len? (append current-licenses license-id) u10) ERR-QUOTA-EXCEEDED) }
      )
    )

    ;; Increment license ID counter
    (var-set next-license-id (+ license-id u1))

    (ok license-id)
  )
)

;; Update quota usage for a license
(define-public (update-quota-usage (license-id uint) (quota-used uint))
  (let (
    (license-info (unwrap! (map-get? licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get holder license-info)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status license-info) "active") ERR-LICENSE-SUSPENDED)
    (asserts! (< block-height (get expiry-date license-info)) ERR-LICENSE-EXPIRED)
    (asserts! (<= quota-used (get quota-limit license-info)) ERR-QUOTA-EXCEEDED)

    (map-set licenses
      { license-id: license-id }
      (merge license-info { quota-used: quota-used })
    )

    (ok true)
  )
)

;; Suspend a license
(define-public (suspend-license (license-id uint))
  (let (
    (license-info (unwrap! (map-get? licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set licenses
      { license-id: license-id }
      (merge license-info { status: "suspended" })
    )

    (ok true)
  )
)

;; Renew a license
(define-public (renew-license (license-id uint) (additional-days uint))
  (let (
    (license-info (unwrap! (map-get? licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
    (new-expiry (+ (get expiry-date license-info) additional-days))
  )
    (asserts! (is-eq tx-sender (get holder license-info)) ERR-NOT-AUTHORIZED)

    (map-set licenses
      { license-id: license-id }
      (merge license-info {
        expiry-date: new-expiry,
        status: "active"
      })
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get license information
(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id })
)

;; Get licenses for a holder
(define-read-only (get-holder-licenses (holder principal))
  (map-get? license-holders { holder: holder })
)

;; Check if license is valid
(define-read-only (is-license-valid (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license-info (and
      (is-eq (get status license-info) "active")
      (< block-height (get expiry-date license-info))
    )
    false
  )
)

;; Get available quota for a license
(define-read-only (get-available-quota (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license-info (- (get quota-limit license-info) (get quota-used license-info))
    u0
  )
)

;; Get license type information
(define-read-only (get-license-type-info (type-name (string-ascii 20)))
  (map-get? license-types { type-name: type-name })
)

;; Admin Functions

;; Update contract admin
(define-public (set-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Add or update license type
(define-public (set-license-type (type-name (string-ascii 20)) (base-fee uint) (max-quota uint) (validity-period uint) (active bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set license-types
      { type-name: type-name }
      {
        base-fee: base-fee,
        max-quota: max-quota,
        validity-period: validity-period,
        active: active
      }
    )

    (ok true)
  )
)
