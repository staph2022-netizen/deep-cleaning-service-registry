;; title: deep_cleaning_service_registry
;; version: 1.0.0
;; summary: Smart contract for Deep Cleaning Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map services
  { service-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 256),
    hourly-rate: uint,
    rating: uint,
    total-jobs: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map service-providers
  { provider: principal }
  {
    service-id: uint,
    is-verified: bool,
    reputation-score: uint
  }
)

(define-map service-reviews
  { review-id: uint }
  {
    service-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 200),
    created-at: uint
  }
)

(define-data-var next-service-id uint u0)
(define-data-var next-review-id uint u0)
(define-data-var total-services uint u0)

(define-public (register-service (name (string-ascii 100)) (description (string-ascii 256)) (hourly-rate uint))
  (let ((service-id (var-get next-service-id)))
    (match (map-get? service-providers { provider: tx-sender })
      existing-provider (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set services
          { service-id: service-id }
          {
            owner: tx-sender,
            name: name,
            description: description,
            hourly-rate: hourly-rate,
            rating: u0,
            total-jobs: u0,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (map-set service-providers
          { provider: tx-sender }
          {
            service-id: service-id,
            is-verified: false,
            reputation-score: u0
          }
        )
        (var-set next-service-id (+ service-id u1))
        (var-set total-services (+ (var-get total-services) u1))
        (ok service-id)
      )
    )
  )
)

(define-public (update-service-rate (service-id uint) (new-rate uint))
  (match (map-get? services { service-id: service-id })
    service-data
    (if (is-eq (get owner service-data) tx-sender)
      (begin
        (map-set services
          { service-id: service-id }
          (merge service-data { hourly-rate: new-rate })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (add-review (service-id uint) (rating uint) (comment (string-ascii 200)))
  (if (and (>= rating u1) (<= rating u5))
    (match (map-get? services { service-id: service-id })
      service-data
      (let ((review-id (var-get next-review-id)))
        (map-set service-reviews
          { review-id: review-id }
          {
            service-id: service-id,
            reviewer: tx-sender,
            rating: rating,
            comment: comment,
            created-at: burn-block-height
          }
        )
        (var-set next-review-id (+ review-id u1))
        (ok review-id)
      )
      (err ERR-NOT-FOUND)
    )
    (err ERR-INVALID-INPUT)
  )
)

(define-public (verify-provider (provider principal))
  (match (map-get? service-providers { provider: provider })
    provider-data
    (if (is-eq tx-sender (as-contract tx-sender))
      (begin
        (map-set service-providers
          { provider: provider }
          (merge provider-data { is-verified: true })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (deactivate-service (service-id uint))
  (match (map-get? services { service-id: service-id })
    service-data
    (if (is-eq (get owner service-data) tx-sender)
      (begin
        (map-set services
          { service-id: service-id }
          (merge service-data { is-active: false })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-provider-info (provider principal))
  (map-get? service-providers { provider: provider })
)

(define-read-only (get-registry-stats)
  {
    total-services: (var-get total-services),
    next-service-id: (var-get next-service-id),
    total-reviews: (var-get next-review-id)
  }
)
