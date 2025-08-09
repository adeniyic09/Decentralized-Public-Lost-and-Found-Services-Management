;; Evidence Storage Management Contract
;; Tracks lost property that may serve as evidence in criminal cases

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-EVIDENCE-NOT-FOUND (err u401))
(define-constant ERR-INVALID-STATUS (err u402))
(define-constant ERR-CASE-NOT-FOUND (err u403))
(define-constant ERR-RETENTION-EXPIRED (err u404))

;; Data Variables
(define-data-var next-evidence-id uint u1)
(define-data-var next-case-id uint u1)
(define-data-var total-evidence-items uint u0)
(define-data-var default-retention-period uint u52560) ;; ~1 year in blocks

;; Evidence Status Constants
(define-constant EVIDENCE-COLLECTED u1)
(define-constant EVIDENCE-PROCESSED u2)
(define-constant EVIDENCE-ACTIVE u3)
(define-constant EVIDENCE-RELEASED u4)
(define-constant EVIDENCE-DESTROYED u5)
(define-constant EVIDENCE-TRANSFERRED u6)

;; Case Status Constants
(define-constant CASE-OPEN u1)
(define-constant CASE-CLOSED u2)
(define-constant CASE-ARCHIVED u3)

;; Data Maps
(define-map evidence-items
  { evidence-id: uint }
  {
    item-id: uint,
    case-id: (optional uint),
    collecting-officer: principal,
    collection-date: uint,
    description: (string-ascii 500),
    location-found: (string-ascii 200),
    status: uint,
    retention-until: uint,
    chain-of-custody: (list 10 { officer: principal, action: (string-ascii 100), timestamp: uint }),
    release-authorized: bool,
    destruction-date: (optional uint)
  }
)

(define-map criminal-cases
  { case-id: uint }
  {
    case-number: (string-ascii 50),
    investigating-officer: principal,
    case-description: (string-ascii 500),
    date-opened: uint,
    date-closed: (optional uint),
    status: uint,
    evidence-items: (list 50 uint)
  }
)

(define-map authorized-officers
  { officer: principal }
  {
    is-active: bool,
    badge-number: (string-ascii 20),
    department: (string-ascii 100),
    evidence-handled: uint
  }
)

(define-map custody-log
  { evidence-id: uint, log-entry: uint }
  {
    officer: principal,
    action: (string-ascii 100),
    timestamp: uint,
    notes: (string-ascii 300)
  }
)

;; Public Functions

;; Collect evidence (mark item as evidence)
(define-public (collect-evidence
  (item-id uint)
  (case-number (string-ascii 50))
  (description (string-ascii 500))
  (location-found (string-ascii 200)))
  (let
    (
      (evidence-id (var-get next-evidence-id))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
      (retention-period (var-get default-retention-period))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (> (len description) u0) ERR-INVALID-STATUS)

    (map-set evidence-items
      { evidence-id: evidence-id }
      {
        item-id: item-id,
        case-id: none,
        collecting-officer: tx-sender,
        collection-date: block-height,
        description: description,
        location-found: location-found,
        status: EVIDENCE-COLLECTED,
        retention-until: (+ block-height retention-period),
        chain-of-custody: (list { officer: tx-sender, action: "COLLECTED", timestamp: block-height }),
        release-authorized: false,
        destruction-date: none
      }
    )

    ;; Update officer statistics
    (map-set authorized-officers
      { officer: tx-sender }
      (merge officer-info { evidence-handled: (+ (get evidence-handled officer-info) u1) })
    )

    (var-set next-evidence-id (+ evidence-id u1))
    (var-set total-evidence-items (+ (var-get total-evidence-items) u1))

    (ok evidence-id)
  )
)

;; Create a criminal case
(define-public (create-case
  (case-number (string-ascii 50))
  (case-description (string-ascii 500)))
  (let
    (
      (case-id (var-get next-case-id))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (> (len case-number) u0) ERR-INVALID-STATUS)

    (map-set criminal-cases
      { case-id: case-id }
      {
        case-number: case-number,
        investigating-officer: tx-sender,
        case-description: case-description,
        date-opened: block-height,
        date-closed: none,
        status: CASE-OPEN,
        evidence-items: (list)
      }
    )

    (var-set next-case-id (+ case-id u1))

    (ok case-id)
  )
)

;; Assign evidence to a case
(define-public (assign-evidence-to-case (evidence-id uint) (case-id uint))
  (let
    (
      (evidence (unwrap! (map-get? evidence-items { evidence-id: evidence-id }) ERR-EVIDENCE-NOT-FOUND))
      (case-info (unwrap! (map-get? criminal-cases { case-id: case-id }) ERR-CASE-NOT-FOUND))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status case-info) CASE-OPEN) ERR-INVALID-STATUS)

    ;; Update evidence with case assignment
    (map-set evidence-items
      { evidence-id: evidence-id }
      (merge evidence {
        case-id: (some case-id),
        status: EVIDENCE-ACTIVE,
        chain-of-custody: (unwrap! (as-max-len?
          (append (get chain-of-custody evidence)
                  { officer: tx-sender, action: "ASSIGNED_TO_CASE", timestamp: block-height }) u10) ERR-INVALID-STATUS)
      })
    )

    ;; Update case with evidence
    (map-set criminal-cases
      { case-id: case-id }
      (merge case-info {
        evidence-items: (unwrap! (as-max-len?
          (append (get evidence-items case-info) evidence-id) u50) ERR-INVALID-STATUS)
      })
    )

    (ok true)
  )
)

;; Update chain of custody
(define-public (update-custody
  (evidence-id uint)
  (action (string-ascii 100))
  (notes (string-ascii 300)))
  (let
    (
      (evidence (unwrap! (map-get? evidence-items { evidence-id: evidence-id }) ERR-EVIDENCE-NOT-FOUND))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (> (len action) u0) ERR-INVALID-STATUS)

    ;; Update chain of custody
    (map-set evidence-items
      { evidence-id: evidence-id }
      (merge evidence {
        chain-of-custody: (unwrap! (as-max-len?
          (append (get chain-of-custody evidence)
                  { officer: tx-sender, action: action, timestamp: block-height }) u10) ERR-INVALID-STATUS)
      })
    )

    (ok true)
  )
)

;; Authorize evidence release
(define-public (authorize-release (evidence-id uint))
  (let
    (
      (evidence (unwrap! (map-get? evidence-items { evidence-id: evidence-id }) ERR-EVIDENCE-NOT-FOUND))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status evidence) EVIDENCE-DESTROYED)) ERR-INVALID-STATUS)

    (map-set evidence-items
      { evidence-id: evidence-id }
      (merge evidence {
        release-authorized: true,
        status: EVIDENCE-RELEASED,
        chain-of-custody: (unwrap! (as-max-len?
          (append (get chain-of-custody evidence)
                  { officer: tx-sender, action: "RELEASE_AUTHORIZED", timestamp: block-height }) u10) ERR-INVALID-STATUS)
      })
    )

    (ok true)
  )
)

;; Close a case
(define-public (close-case (case-id uint))
  (let
    (
      (case-info (unwrap! (map-get? criminal-cases { case-id: case-id }) ERR-CASE-NOT-FOUND))
      (officer-info (unwrap! (map-get? authorized-officers { officer: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active officer-info) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status case-info) CASE-OPEN) ERR-INVALID-STATUS)

    (map-set criminal-cases
      { case-id: case-id }
      (merge case-info {
        status: CASE-CLOSED,
        date-closed: (some block-height)
      })
    )

    (ok true)
  )
)

;; Add authorized officer
(define-public (add-officer
  (officer principal)
  (badge-number (string-ascii 20))
  (department (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set authorized-officers
      { officer: officer }
      {
        is-active: true,
        badge-number: badge-number,
        department: department,
        evidence-handled: u0
      }
    )

    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-evidence (evidence-id uint))
  (map-get? evidence-items { evidence-id: evidence-id })
)

(define-read-only (get-case (case-id uint))
  (map-get? criminal-cases { case-id: case-id })
)

(define-read-only (get-officer-info (officer principal))
  (map-get? authorized-officers { officer: officer })
)

(define-read-only (is-authorized-officer (officer principal))
  (match (map-get? authorized-officers { officer: officer })
    info (get is-active info)
    false
  )
)

(define-read-only (get-total-evidence-items)
  (var-get total-evidence-items)
)

(define-read-only (get-next-evidence-id)
  (var-get next-evidence-id)
)

(define-read-only (get-next-case-id)
  (var-get next-case-id)
)

(define-read-only (is-evidence-releasable (evidence-id uint))
  (match (map-get? evidence-items { evidence-id: evidence-id })
    evidence (and (get release-authorized evidence)
                  (not (is-eq (get status evidence) EVIDENCE-DESTROYED)))
    false
  )
)
