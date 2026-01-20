(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-initiative-not-found (err u102))

(define-data-var initiative-counter uint u0)

(define-map carbon-initiatives
  { initiative-id: uint }
  {
    consultant: principal,
    initiative-name: (string-ascii 50),
    baseline-emissions: uint,
    current-emissions: uint,
    reduction-target: uint
  }
)

(define-map emissions-calculation
  { initiative-id: uint, calc-id: uint }
  {
    calculation-date: uint,
    scope-1: uint,
    scope-2: uint,
    scope-3: uint,
    total-emissions: uint
  }
)

(define-map reduction-strategies
  { initiative-id: uint, strategy-id: uint }
  {
    strategy-name: (string-ascii 50),
    estimated-savings: uint,
    implementation-status: (string-ascii 20),
    impact-date: uint
  }
)

(define-map offset-coordination
  { initiative-id: uint, offset-id: uint }
  {
    offset-type: (string-ascii 30),
    volume-units: uint,
    carbon-credits: uint,
    verification-status: (string-ascii 15)
  }
)

(define-map reporting-data
  { initiative-id: uint, report-id: uint }
  {
    report-period: uint,
    total-reduction: uint,
    reduction-percentage: uint,
    reporting-date: uint
  }
)

(define-public (create-initiative
  (initiative-name (string-ascii 50))
  (baseline uint)
  (target uint))
  (let ((initiative-id (var-get initiative-counter)))
    (asserts! (> baseline u0) err-invalid-amount)
    (asserts! (> target u0) err-invalid-amount)
    (map-set carbon-initiatives
      { initiative-id: initiative-id }
      {
        consultant: tx-sender,
        initiative-name: initiative-name,
        baseline-emissions: baseline,
        current-emissions: baseline,
        reduction-target: target
      }
    )
    (var-set initiative-counter (+ initiative-id u1))
    (ok initiative-id)
  )
)

(define-public (calculate-emissions
  (initiative-id uint)
  (calc-id uint)
  (s1 uint)
  (s2 uint)
  (s3 uint))
  (let ((initiative (map-get? carbon-initiatives { initiative-id: initiative-id })))
    (asserts! (is-some initiative) err-initiative-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic initiative))) err-unauthorized)
    (let ((total (+ s1 (+ s2 s3))))
      (map-set emissions-calculation
        { initiative-id: initiative-id, calc-id: calc-id }
        {
          calculation-date: burn-block-height,
          scope-1: s1,
          scope-2: s2,
          scope-3: s3,
          total-emissions: total
        }
      )
      (map-set carbon-initiatives
        { initiative-id: initiative-id }
        (merge (unwrap-panic initiative) { current-emissions: total })
      )
    )
    (ok true)
  )
)

(define-public (implement-strategy
  (initiative-id uint)
  (strategy-id uint)
  (strategy-name (string-ascii 50))
  (savings uint))
  (let ((initiative (map-get? carbon-initiatives { initiative-id: initiative-id })))
    (asserts! (is-some initiative) err-initiative-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic initiative))) err-unauthorized)
    (map-set reduction-strategies
      { initiative-id: initiative-id, strategy-id: strategy-id }
      {
        strategy-name: strategy-name,
        estimated-savings: savings,
        implementation-status: "active",
        impact-date: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (coordinate-offset
  (initiative-id uint)
  (offset-id uint)
  (offset-type (string-ascii 30))
  (volume uint)
  (credits uint))
  (let ((initiative (map-get? carbon-initiatives { initiative-id: initiative-id })))
    (asserts! (is-some initiative) err-initiative-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic initiative))) err-unauthorized)
    (map-set offset-coordination
      { initiative-id: initiative-id, offset-id: offset-id }
      {
        offset-type: offset-type,
        volume-units: volume,
        carbon-credits: credits,
        verification-status: "pending"
      }
    )
    (ok true)
  )
)

(define-public (generate-report
  (initiative-id uint)
  (report-id uint)
  (period uint)
  (reduction uint)
  (percentage uint))
  (let ((initiative (map-get? carbon-initiatives { initiative-id: initiative-id })))
    (asserts! (is-some initiative) err-initiative-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic initiative))) err-unauthorized)
    (asserts! (and (>= percentage u0) (<= percentage u100)) err-invalid-amount)
    (map-set reporting-data
      { initiative-id: initiative-id, report-id: report-id }
      {
        report-period: period,
        total-reduction: reduction,
        reduction-percentage: percentage,
        reporting-date: burn-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-initiative (initiative-id uint))
  (map-get? carbon-initiatives { initiative-id: initiative-id })
)

(define-read-only (get-emissions (initiative-id uint) (calc-id uint))
  (map-get? emissions-calculation { initiative-id: initiative-id, calc-id: calc-id })
)

(define-read-only (get-offset (initiative-id uint) (offset-id uint))
  (map-get? offset-coordination { initiative-id: initiative-id, offset-id: offset-id })
)
