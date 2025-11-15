
(define-constant mediation-admin tx-sender)
(define-constant dispute-filing-fee u500)
(define-constant mediator-registration-fee u2000)
(define-constant min-mediator-rating u70)

(define-data-var total-disputes uint u0)
(define-data-var resolved-disputes uint u0)
(define-data-var active-mediators uint u0)
(define-data-var settlements-enforced uint u0)

(define-map mediator-registry principal { registered: bool, rating: uint, disputes-handled: uint })
(define-map dispute-registry { dispute-id: uint } { party-a: principal, party-b: principal, status: (string-ascii 32), filing-date: uint })
(define-map dispute-assessments { dispute-id: uint } { mediator: principal, assessment: (string-ascii 256), severity: uint })
(define-map negotiation-sessions { session-id: uint } { dispute-id: uint, mediator: principal, outcome: (string-ascii 128) })
(define-map settlement-agreements { agreement-id: uint } { dispute-id: uint, terms: (string-ascii 256), both-agreed: bool })
(define-map enforcement-records { enforcement-id: uint } { agreement-id: uint, enforced-date: uint, status: (string-ascii 32) })

(define-public (register-mediator)
  (begin
    (asserts! (is-none (map-get? mediator-registry tx-sender)) (err u1))
    (map-set mediator-registry tx-sender { registered: false, rating: u0, disputes-handled: u0 })
    (ok true)))

(define-public (approve-mediator (mediator principal))
  (begin
    (asserts! (is-eq tx-sender mediation-admin) (err u2))
    (match (map-get? mediator-registry mediator)
      mediator-data
        (begin
          (map-set mediator-registry mediator (merge mediator-data { registered: true }))
          (var-set active-mediators (+ (var-get active-mediators) u1))
          (ok true))
      (err u3))))

(define-public (file-dispute (party-b principal))
  (let ((dispute-id (var-get total-disputes)))
    (map-set dispute-registry { dispute-id: dispute-id } { party-a: tx-sender, party-b: party-b, status: "filed", filing-date: u0 })
    (var-set total-disputes (+ dispute-id u1))
    (ok dispute-id)))

(define-public (assess-dispute (dispute-id uint) (assessment (string-ascii 256)) (severity uint))
  (begin
    (asserts! (is-some (map-get? mediator-registry tx-sender)) (err u4))
    (asserts! (<= severity u10) (err u5))
    (map-set dispute-assessments { dispute-id: dispute-id } { mediator: tx-sender, assessment: assessment, severity: severity })
    (ok true)))

(define-public (facilitate-negotiation (session-id uint) (dispute-id uint) (outcome (string-ascii 128)))
  (begin
    (asserts! (is-some (map-get? mediator-registry tx-sender)) (err u6))
    (match (map-get? dispute-registry { dispute-id: dispute-id })
      dispute
        (begin
          (map-set negotiation-sessions { session-id: session-id } { dispute-id: dispute-id, mediator: tx-sender, outcome: outcome })
          (ok true))
      (err u7))))

(define-public (propose-settlement (agreement-id uint) (dispute-id uint) (terms (string-ascii 256)))
  (begin
    (match (map-get? dispute-registry { dispute-id: dispute-id })
      dispute
        (begin
          (map-set settlement-agreements { agreement-id: agreement-id } { dispute-id: dispute-id, terms: terms, both-agreed: false })
          (ok true))
      (err u8))))

(define-public (agree-to-settlement (agreement-id uint))
  (begin
    (match (map-get? settlement-agreements { agreement-id: agreement-id })
      agreement
        (begin
          (map-set settlement-agreements { agreement-id: agreement-id } (merge agreement { both-agreed: true }))
          (var-set resolved-disputes (+ (var-get resolved-disputes) u1))
          (ok true))
      (err u9))))

(define-public (enforce-settlement (enforcement-id uint) (agreement-id uint))
  (begin
    (asserts! (is-eq tx-sender mediation-admin) (err u10))
    (map-set enforcement-records { enforcement-id: enforcement-id } { agreement-id: agreement-id, enforced-date: u0, status: "enforced" })
    (var-set settlements-enforced (+ (var-get settlements-enforced) u1))
    (ok true)))

(define-read-only (get-mediator-profile (mediator principal))
  (map-get? mediator-registry mediator))

(define-read-only (get-dispute (dispute-id uint))
  (map-get? dispute-registry { dispute-id: dispute-id }))

(define-read-only (get-assessment (dispute-id uint))
  (map-get? dispute-assessments { dispute-id: dispute-id }))

(define-read-only (get-negotiation-session (session-id uint))
  (map-get? negotiation-sessions { session-id: session-id }))

(define-read-only (get-settlement-agreement (agreement-id uint))
  (map-get? settlement-agreements { agreement-id: agreement-id }))

(define-read-only (get-enforcement-record (enforcement-id uint))
  (map-get? enforcement-records { enforcement-id: enforcement-id }))

(define-read-only (get-platform-statistics)
  { total-disputes: (var-get total-disputes), resolved-disputes: (var-get resolved-disputes), active-mediators: (var-get active-mediators), settlements-enforced: (var-get settlements-enforced) })

