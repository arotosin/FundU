;; FundU - Decentralized Crowdfunding Platform
;; A smart contract for creating and managing fundraising campaigns

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-campaign-ended (err u103))
(define-constant err-campaign-active (err u104))
(define-constant err-goal-not-reached (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-no-contribution (err u109))

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var platform-fee uint u250) ;; 2.5% fee (250/10000)

;; Data Maps
(define-map campaigns
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    goal: uint,
    raised: uint,
    deadline: uint,
    active: bool,
    claimed: bool
  }
)

(define-map contributions
  {campaign-id: uint, contributor: principal}
  uint
)

(define-map campaign-contributors
  {campaign-id: uint, contributor: principal}
  bool
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns campaign-id)
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (default-to u0 (map-get? contributions {campaign-id: campaign-id, contributor: contributor}))
)

(define-read-only (get-campaign-nonce)
  (var-get campaign-nonce)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

(define-read-only (is-campaign-successful (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (>= (get raised campaign) (get goal campaign))
    false
  )
)

(define-read-only (is-campaign-ended (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (>= stacks-block-height (get deadline campaign))
    false
  )
)

;; Public functions
(define-public (create-campaign (title (string-ascii 100)) (description (string-ascii 500)) (goal uint) (duration uint))
  (let
    (
      (campaign-id (var-get campaign-nonce))
      (deadline (+ stacks-block-height duration))
    )
    (asserts! (> goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    (map-set campaigns campaign-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        goal: goal,
        raised: u0,
        deadline: deadline,
        active: true,
        claimed: false
      }
    )
    
    (var-set campaign-nonce (+ campaign-id u1))
    (ok campaign-id)
  )
)

(define-public (contribute (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (current-contribution (get-contribution campaign-id tx-sender))
    )
    (asserts! (get active campaign) err-campaign-ended)
    (asserts! (< stacks-block-height (get deadline campaign)) err-campaign-ended)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set contributions
      {campaign-id: campaign-id, contributor: tx-sender}
      (+ current-contribution amount)
    )
    
    (map-set campaign-contributors
      {campaign-id: campaign-id, contributor: tx-sender}
      true
    )
    
    (map-set campaigns campaign-id
      (merge campaign {raised: (+ (get raised campaign) amount)})
    )
    
    (ok true)
  )
)

(define-public (claim-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (raised-amount (get raised campaign))
      (fee-amount (/ (* raised-amount (var-get platform-fee)) u10000))
      (payout-amount (- raised-amount fee-amount))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (>= stacks-block-height (get deadline campaign)) err-campaign-active)
    (asserts! (>= raised-amount (get goal campaign)) err-goal-not-reached)
    (asserts! (not (get claimed campaign)) err-already-claimed)
    
    (try! (as-contract (stx-transfer? payout-amount tx-sender (get creator campaign))))
    (try! (as-contract (stx-transfer? fee-amount tx-sender contract-owner)))
    
    (map-set campaigns campaign-id
      (merge campaign {claimed: true, active: false})
    )
    
    (ok payout-amount)
  )
)

(define-public (refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (contribution (get-contribution campaign-id tx-sender))
    )
    (asserts! (>= stacks-block-height (get deadline campaign)) err-campaign-active)
    (asserts! (< (get raised campaign) (get goal campaign)) err-goal-not-reached)
    (asserts! (> contribution u0) err-no-contribution)
    
    (try! (as-contract (stx-transfer? contribution tx-sender tx-sender)))
    
    (map-set contributions
      {campaign-id: campaign-id, contributor: tx-sender}
      u0
    )
    
    (ok contribution)
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-ended)
    
    (map-set campaigns campaign-id
      (merge campaign {active: false})
    )
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10% fee
    (var-set platform-fee new-fee)
    (ok true)
  )
)