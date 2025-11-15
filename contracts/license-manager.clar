(define-map content-licenses
  { license-id: uint }
  {
    content-title: (string-ascii 256),
    content-type: (string-ascii 100),
    owner-principal: principal,
    royalty-percentage: uint,
    license-status: (string-ascii 50),
    total-revenue: uint
  }
)

(define-map rights-negotiations
  { negotiation-id: uint }
  {
    content-id: uint,
    negotiating-party: principal,
    terms: (string-ascii 500),
    status: (string-ascii 50),
    agreed-rate: uint
  }
)

(define-map compliance-records
  { record-id: uint }
  {
    license-id: uint,
    compliance-date: uint,
    audit-status: (string-ascii 50),
    notes: (string-ascii 300)
  }
)

(define-map royalty-tracking
  { tracking-id: uint }
  {
    license-id: uint,
    period-revenue: uint,
    royalty-amount: uint,
    payout-status: (string-ascii 50),
    period-month: uint
  }
)

(define-data-var total-licenses uint u0)
(define-data-var total-negotiations uint u0)
(define-data-var total-compliance uint u0)
(define-data-var total-royalties uint u0)
(define-data-var manager-principal principal tx-sender)

(define-public (register-content-license (title (string-ascii 256)) (content-type (string-ascii 100)) (owner principal) (royalty-pct uint))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (asserts! (<= royalty-pct u100) (err u101))
    (let ((license-id (var-get total-licenses)))
      (map-set content-licenses
        { license-id: license-id }
        {
          content-title: title,
          content-type: content-type,
          owner-principal: owner,
          royalty-percentage: royalty-pct,
          license-status: "active",
          total-revenue: u0
        }
      )
      (var-set total-licenses (+ (var-get total-licenses) u1))
      (ok license-id)
    )
  )
)

(define-public (update-license-status (license-id uint) (new-status (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (match (map-get? content-licenses { license-id: license-id })
      license
        (begin
          (map-set content-licenses
            { license-id: license-id }
            (merge license { license-status: new-status })
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-public (initiate-rights-negotiation (license-id uint) (party principal) (terms (string-ascii 500)) (proposed-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (asserts! (is-some (map-get? content-licenses { license-id: license-id })) (err u102))
    (let ((negotiation-id (var-get total-negotiations)))
      (map-set rights-negotiations
        { negotiation-id: negotiation-id }
        {
          content-id: license-id,
          negotiating-party: party,
          terms: terms,
          status: "pending",
          agreed-rate: proposed-rate
        }
      )
      (var-set total-negotiations (+ (var-get total-negotiations) u1))
      (ok negotiation-id)
    )
  )
)

(define-public (finalize-negotiation (negotiation-id uint) (final-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (match (map-get? rights-negotiations { negotiation-id: negotiation-id })
      negotiation
        (begin
          (map-set rights-negotiations
            { negotiation-id: negotiation-id }
            (merge negotiation
              {
                status: "finalized",
                agreed-rate: final-rate
              }
            )
          )
          (ok true)
        )
      (err u103)
    )
  )
)

(define-public (record-compliance (license-id uint) (audit-status (string-ascii 50)) (notes (string-ascii 300)))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (asserts! (is-some (map-get? content-licenses { license-id: license-id })) (err u102))
    (let ((record-id (var-get total-compliance)))
      (map-set compliance-records
        { record-id: record-id }
        {
          license-id: license-id,
          compliance-date: u0,
          audit-status: audit-status,
          notes: notes
        }
      )
      (var-set total-compliance (+ (var-get total-compliance) u1))
      (ok record-id)
    )
  )
)

(define-public (record-royalty (license-id uint) (period-revenue uint) (period-month uint))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (match (map-get? content-licenses { license-id: license-id })
      license
        (let ((royalty-amt (* period-revenue (get royalty-percentage license) (/ u1 u100))))
          (let ((tracking-id (var-get total-royalties)))
            (map-set royalty-tracking
              { tracking-id: tracking-id }
              {
                license-id: license-id,
                period-revenue: period-revenue,
                royalty-amount: royalty-amt,
                payout-status: "pending",
                period-month: period-month
              }
            )
            (map-set content-licenses
              { license-id: license-id }
              (merge license { total-revenue: (+ (get total-revenue license) period-revenue) })
            )
            (var-set total-royalties (+ (var-get total-royalties) u1))
            (ok tracking-id)
          )
        )
      (err u102)
    )
  )
)

(define-public (process-royalty-payout (tracking-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get manager-principal)) (err u100))
    (match (map-get? royalty-tracking { tracking-id: tracking-id })
      tracking
        (begin
          (map-set royalty-tracking
            { tracking-id: tracking-id }
            (merge tracking { payout-status: "completed" })
          )
          (ok true)
        )
      (err u104)
    )
  )
)

(define-read-only (get-license (license-id uint))
  (map-get? content-licenses { license-id: license-id })
)

(define-read-only (get-negotiation (negotiation-id uint))
  (map-get? rights-negotiations { negotiation-id: negotiation-id })
)

(define-read-only (get-compliance-record (record-id uint))
  (map-get? compliance-records { record-id: record-id })
)

(define-read-only (get-royalty-tracking (tracking-id uint))
  (map-get? royalty-tracking { tracking-id: tracking-id })
)

(define-read-only (get-total-licenses)
  (var-get total-licenses)
)

(define-read-only (get-total-negotiations)
  (var-get total-negotiations)
)

