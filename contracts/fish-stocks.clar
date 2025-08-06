;; Fish Stock Monitoring and Conservation Contract
;; Tracks fish populations and implements sustainable fishing practices

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SPECIES-NOT-FOUND (err u201))
(define-constant ERR-INVALID-CATCH-AMOUNT (err u202))
(define-constant ERR-QUOTA-EXCEEDED (err u203))
(define-constant ERR-SEASON-CLOSED (err u204))
(define-constant ERR-AREA-RESTRICTED (err u205))

;; Data Variables
(define-data-var next-report-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps
(define-map fish-species
  { species-name: (string-ascii 30) }
  {
    total-population: uint,
    sustainable-quota: uint,
    current-catch: uint,
    conservation-status: (string-ascii 20),
    minimum-size: uint,
    spawning-season-start: uint,
    spawning-season-end: uint,
    active: bool
  }
)

(define-map catch-reports
  { report-id: uint }
  {
    reporter: principal,
    species: (string-ascii 30),
    catch-amount: uint,
    catch-location: (string-ascii 50),
    catch-date: uint,
    license-id: uint,
    verified: bool
  }
)

(define-map fishing-areas
  { area-id: uint }
  {
    area-name: (string-ascii 50),
    coordinates: (string-ascii 100),
    status: (string-ascii 20),
    restrictions: (string-ascii 100),
    quota-limit: uint,
    current-catch: uint
  }
)

(define-map seasonal-restrictions
  { species: (string-ascii 30), area-id: uint }
  {
    start-date: uint,
    end-date: uint,
    restriction-type: (string-ascii 20),
    active: bool
  }
)

;; Initialize common fish species
(map-set fish-species
  { species-name: "salmon" }
  {
    total-population: u1000000,
    sustainable-quota: u50000,
    current-catch: u0,
    conservation-status: "stable",
    minimum-size: u30,
    spawning-season-start: u90,
    spawning-season-end: u150,
    active: true
  }
)

(map-set fish-species
  { species-name: "cod" }
  {
    total-population: u800000,
    sustainable-quota: u40000,
    current-catch: u0,
    conservation-status: "vulnerable",
    minimum-size: u35,
    spawning-season-start: u60,
    spawning-season-end: u120,
    active: true
  }
)

(map-set fish-species
  { species-name: "tuna" }
  {
    total-population: u500000,
    sustainable-quota: u25000,
    current-catch: u0,
    conservation-status: "endangered",
    minimum-size: u50,
    spawning-season-start: u120,
    spawning-season-end: u180,
    active: true
  }
)

;; Public Functions

;; Report a catch
(define-public (report-catch (species (string-ascii 30)) (catch-amount uint) (catch-location (string-ascii 50)) (license-id uint))
  (let (
    (report-id (var-get next-report-id))
    (species-info (unwrap! (map-get? fish-species { species-name: species }) ERR-SPECIES-NOT-FOUND))
    (current-day (mod block-height u365))
  )
    (asserts! (> catch-amount u0) ERR-INVALID-CATCH-AMOUNT)
    (asserts! (get active species-info) ERR-SPECIES-NOT-FOUND)

    ;; Check if it's spawning season
    (asserts! (not (and
      (>= current-day (get spawning-season-start species-info))
      (<= current-day (get spawning-season-end species-info))
    )) ERR-SEASON-CLOSED)

    ;; Check quota limits
    (let (
      (new-total-catch (+ (get current-catch species-info) catch-amount))
    )
      (asserts! (<= new-total-catch (get sustainable-quota species-info)) ERR-QUOTA-EXCEEDED)

      ;; Create catch report
      (map-set catch-reports
        { report-id: report-id }
        {
          reporter: tx-sender,
          species: species,
          catch-amount: catch-amount,
          catch-location: catch-location,
          catch-date: block-height,
          license-id: license-id,
          verified: false
        }
      )

      ;; Update species catch total
      (map-set fish-species
        { species-name: species }
        (merge species-info { current-catch: new-total-catch })
      )

      ;; Increment report ID
      (var-set next-report-id (+ report-id u1))

      (ok report-id)
    )
  )
)

;; Verify a catch report (admin only)
(define-public (verify-catch-report (report-id uint))
  (let (
    (report-info (unwrap! (map-get? catch-reports { report-id: report-id }) ERR-SPECIES-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set catch-reports
      { report-id: report-id }
      (merge report-info { verified: true })
    )

    (ok true)
  )
)

;; Update fish population data
(define-public (update-population (species (string-ascii 30)) (new-population uint) (new-quota uint))
  (let (
    (species-info (unwrap! (map-get? fish-species { species-name: species }) ERR-SPECIES-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set fish-species
      { species-name: species }
      (merge species-info {
        total-population: new-population,
        sustainable-quota: new-quota
      })
    )

    (ok true)
  )
)

;; Set conservation status
(define-public (set-conservation-status (species (string-ascii 30)) (status (string-ascii 20)))
  (let (
    (species-info (unwrap! (map-get? fish-species { species-name: species }) ERR-SPECIES-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set fish-species
      { species-name: species }
      (merge species-info { conservation-status: status })
    )

    (ok true)
  )
)

;; Reset seasonal catch totals (admin only)
(define-public (reset-seasonal-catch (species (string-ascii 30)))
  (let (
    (species-info (unwrap! (map-get? fish-species { species-name: species }) ERR-SPECIES-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set fish-species
      { species-name: species }
      (merge species-info { current-catch: u0 })
    )

    (ok true)
  )
)

;; Create fishing area
(define-public (create-fishing-area (area-id uint) (area-name (string-ascii 50)) (coordinates (string-ascii 100)) (quota-limit uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set fishing-areas
      { area-id: area-id }
      {
        area-name: area-name,
        coordinates: coordinates,
        status: "open",
        restrictions: "",
        quota-limit: quota-limit,
        current-catch: u0
      }
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get species information
(define-read-only (get-species-info (species (string-ascii 30)))
  (map-get? fish-species { species-name: species })
)

;; Get catch report
(define-read-only (get-catch-report (report-id uint))
  (map-get? catch-reports { report-id: report-id })
)

;; Check if fishing is allowed for species
(define-read-only (is-fishing-allowed (species (string-ascii 30)))
  (match (map-get? fish-species { species-name: species })
    species-info
    (let (
      (current-day (mod block-height u365))
    )
      (and
        (get active species-info)
        (< (get current-catch species-info) (get sustainable-quota species-info))
        (not (and
          (>= current-day (get spawning-season-start species-info))
          (<= current-day (get spawning-season-end species-info))
        ))
      )
    )
    false
  )
)

;; Get remaining quota for species
(define-read-only (get-remaining-quota (species (string-ascii 30)))
  (match (map-get? fish-species { species-name: species })
    species-info (- (get sustainable-quota species-info) (get current-catch species-info))
    u0
  )
)

;; Get fishing area info
(define-read-only (get-area-info (area-id uint))
  (map-get? fishing-areas { area-id: area-id })
)

;; Admin Functions

;; Set contract admin
(define-public (set-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Add new fish species
(define-public (add-species (species-name (string-ascii 30)) (population uint) (quota uint) (min-size uint) (spawn-start uint) (spawn-end uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

    (map-set fish-species
      { species-name: species-name }
      {
        total-population: population,
        sustainable-quota: quota,
        current-catch: u0,
        conservation-status: "stable",
        minimum-size: min-size,
        spawning-season-start: spawn-start,
        spawning-season-end: spawn-end,
        active: true
      }
    )

    (ok true)
  )
)
