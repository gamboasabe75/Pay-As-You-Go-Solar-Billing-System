(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-METER-NOT-FOUND (err u404))
(define-constant ERR-REFUND-EXPIRED (err u403))
(define-constant ERR-INVALID-AMOUNT (err u400))

(define-constant ERR-TIER-NOT-FOUND (err u405))

(define-data-var tier-low-threshold uint u1000000)
(define-data-var tier-medium-threshold uint u5000000)
(define-data-var tier-low-discount uint u10)
(define-data-var tier-medium-discount uint u5)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-meters uint u0)

(define-map user-accounts principal {
  balance: uint,
  total-purchased: uint,
  total-consumed: uint,
  meter-id: (optional uint)
})

(define-map smart-meters uint {
  owner: principal,
  energy-rate: uint,
  consumed-today: uint,
  last-reading: uint,
  is-active: bool
})

(define-map energy-purchases principal {
  amount: uint,
  timestamp: uint,
  refund-deadline: uint
})

(define-map consumption-receipts {user: principal, timestamp: uint} {
  energy-used: uint,
  cost: uint,
  meter-reading: uint
})

(define-public (register-user (meter-rate uint))
  (let ((meter-id (+ (var-get total-meters) u1)))
    (asserts! (> meter-rate u0) ERR-INVALID-AMOUNT)
    (map-set user-accounts tx-sender {
      balance: u0,
      total-purchased: u0,
      total-consumed: u0,
      meter-id: (some meter-id)
    })
    (map-set smart-meters meter-id {
      owner: tx-sender,
      energy-rate: meter-rate,
      consumed-today: u0,
      last-reading: u0,
      is-active: true
    })
    (var-set total-meters meter-id)
    (ok meter-id)))

(define-public (purchase-energy (amount uint))
  (let (
    (user-account (default-to {balance: u0, total-purchased: u0, total-consumed: u0, meter-id: none} 
                              (map-get? user-accounts tx-sender)))
    (current-block stacks-block-height)
    (refund-deadline (+ current-block u144))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-accounts tx-sender {
      balance: (+ (get balance user-account) amount),
      total-purchased: (+ (get total-purchased user-account) amount),
      total-consumed: (get total-consumed user-account),
      meter-id: (get meter-id user-account)
    })
    (map-set energy-purchases tx-sender {
      amount: amount,
      timestamp: current-block,
      refund-deadline: refund-deadline
    })
    (ok amount)))

(define-public (consume-energy (energy-units uint))
  (let (
    (user-account (unwrap! (map-get? user-accounts tx-sender) ERR-NOT-AUTHORIZED))
    (meter-id (unwrap! (get meter-id user-account) ERR-METER-NOT-FOUND))
    (smart-meter (unwrap! (map-get? smart-meters meter-id) ERR-METER-NOT-FOUND))
    (energy-cost (* energy-units (get energy-rate smart-meter)))
    (current-block stacks-block-height)
  )
    (asserts! (get is-active smart-meter) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get balance user-account) energy-cost) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> energy-units u0) ERR-INVALID-AMOUNT)
    
    (map-set user-accounts tx-sender {
      balance: (- (get balance user-account) energy-cost),
      total-purchased: (get total-purchased user-account),
      total-consumed: (+ (get total-consumed user-account) energy-cost),
      meter-id: (get meter-id user-account)
    })
    
    (map-set smart-meters meter-id {
      owner: (get owner smart-meter),
      energy-rate: (get energy-rate smart-meter),
      consumed-today: (+ (get consumed-today smart-meter) energy-units),
      last-reading: (+ (get last-reading smart-meter) energy-units),
      is-active: (get is-active smart-meter)
    })
    
    (map-set consumption-receipts {user: tx-sender, timestamp: current-block} {
      energy-used: energy-units,
      cost: energy-cost,
      meter-reading: (+ (get last-reading smart-meter) energy-units)
    })
    
    (ok energy-cost)))

(define-public (request-refund)
  (let (
    (user-account (unwrap! (map-get? user-accounts tx-sender) ERR-NOT-AUTHORIZED))
    (purchase-data (unwrap! (map-get? energy-purchases tx-sender) ERR-NOT-AUTHORIZED))
    (current-block stacks-block-height)
    (unused-balance (get balance user-account))
  )
    (asserts! (<= current-block (get refund-deadline purchase-data)) ERR-REFUND-EXPIRED)
    (asserts! (> unused-balance u0) ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? unused-balance tx-sender tx-sender)))
    
    (map-set user-accounts tx-sender {
      balance: u0,
      total-purchased: (get total-purchased user-account),
      total-consumed: (get total-consumed user-account),
      meter-id: (get meter-id user-account)
    })
    
    (map-delete energy-purchases tx-sender)
    (ok unused-balance)))

(define-public (update-meter-rate (new-rate uint))
  (let (
    (user-account (unwrap! (map-get? user-accounts tx-sender) ERR-NOT-AUTHORIZED))
    (meter-id (unwrap! (get meter-id user-account) ERR-METER-NOT-FOUND))
    (smart-meter (unwrap! (map-get? smart-meters meter-id) ERR-METER-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get owner smart-meter)) ERR-NOT-AUTHORIZED)
    (asserts! (> new-rate u0) ERR-INVALID-AMOUNT)
    
    (map-set smart-meters meter-id (merge smart-meter {energy-rate: new-rate}))
    (ok new-rate)))

(define-public (toggle-meter-status)
  (let (
    (user-account (unwrap! (map-get? user-accounts tx-sender) ERR-NOT-AUTHORIZED))
    (meter-id (unwrap! (get meter-id user-account) ERR-METER-NOT-FOUND))
    (smart-meter (unwrap! (map-get? smart-meters meter-id) ERR-METER-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get owner smart-meter)) ERR-NOT-AUTHORIZED)
    
    (map-set smart-meters meter-id (merge smart-meter {is-active: (not (get is-active smart-meter))}))
    (ok (not (get is-active smart-meter)))))

(define-read-only (get-user-account (user principal))
  (map-get? user-accounts user))

(define-read-only (get-smart-meter (meter-id uint))
  (map-get? smart-meters meter-id))

(define-read-only (get-consumption-receipt (user principal) (timestamp uint))
  (map-get? consumption-receipts {user: user, timestamp: timestamp}))

(define-read-only (get-purchase-info (user principal))
  (map-get? energy-purchases user))

(define-read-only (get-contract-info)
  {
    total-meters: (var-get total-meters),
    owner: (var-get contract-owner),
    current-block: stacks-block-height
  })


(define-map user-consumption-tier principal {
  current-tier: (string-ascii 10),
  discount-percentage: uint,
  last-updated: uint
})

(define-read-only (calculate-user-tier (total-consumed uint))
  (if (<= total-consumed (var-get tier-low-threshold))
    {tier: "Low", discount: (var-get tier-low-discount)}
    (if (<= total-consumed (var-get tier-medium-threshold))
      {tier: "Medium", discount: (var-get tier-medium-discount)}
      {tier: "High", discount: u0})))

(define-read-only (calculate-discounted-cost (base-cost uint) (discount-pct uint))
  (let ((discount-amount (/ (* base-cost discount-pct) u100)))
    (- base-cost discount-amount)))

(define-public (consume-energy-with-tier (energy-units uint))
  (let (
    (user-account (unwrap! (map-get? user-accounts tx-sender) ERR-NOT-AUTHORIZED))
    (meter-id (unwrap! (get meter-id user-account) ERR-METER-NOT-FOUND))
    (smart-meter (unwrap! (map-get? smart-meters meter-id) ERR-METER-NOT-FOUND))
    (base-cost (* energy-units (get energy-rate smart-meter)))
    (tier-info (calculate-user-tier (get total-consumed user-account)))
    (discount-pct (get discount tier-info))
    (final-cost (calculate-discounted-cost base-cost discount-pct))
    (current-block stacks-block-height)
  )
    (asserts! (get is-active smart-meter) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get balance user-account) final-cost) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> energy-units u0) ERR-INVALID-AMOUNT)
    
    (map-set user-accounts tx-sender {
      balance: (- (get balance user-account) final-cost),
      total-purchased: (get total-purchased user-account),
      total-consumed: (+ (get total-consumed user-account) final-cost),
      meter-id: (get meter-id user-account)
    })
    
    (map-set smart-meters meter-id {
      owner: (get owner smart-meter),
      energy-rate: (get energy-rate smart-meter),
      consumed-today: (+ (get consumed-today smart-meter) energy-units),
      last-reading: (+ (get last-reading smart-meter) energy-units),
      is-active: (get is-active smart-meter)
    })
    
    (map-set user-consumption-tier tx-sender {
      current-tier: (get tier tier-info),
      discount-percentage: discount-pct,
      last-updated: current-block
    })
    
    (map-set consumption-receipts {user: tx-sender, timestamp: current-block} {
      energy-used: energy-units,
      cost: final-cost,
      meter-reading: (+ (get last-reading smart-meter) energy-units)
    })
    
    (ok final-cost)))

(define-read-only (get-user-tier (user principal))
  (map-get? user-consumption-tier user))

(define-read-only (get-tier-thresholds)
  {
    low-threshold: (var-get tier-low-threshold),
    medium-threshold: (var-get tier-medium-threshold),
    low-discount: (var-get tier-low-discount),
    medium-discount: (var-get tier-medium-discount)
  })