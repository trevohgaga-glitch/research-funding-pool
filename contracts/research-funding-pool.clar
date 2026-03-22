;; Research Funding Pool Smart Contract
;; A decentralized platform for academics to vote on and fund open-source research proposals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-not-approved (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-invalid-duration (err u111))
(define-constant err-unauthorized (err u112))
(define-constant err-proposal-active (err u113))

;; Configuration constants
(define-constant min-voting-period u144) ;; Minimum blocks for voting (~1 day)
(define-constant max-voting-period u1008) ;; Maximum blocks for voting (~1 week)
(define-constant approval-threshold u60) ;; 60% approval required
(define-constant max-funding-amount u100000000000) ;; Maximum 100,000 STX (in microSTX)
(define-constant min-funding-amount u1000000) ;; Minimum 1 STX

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var academic-counter uint u0)
(define-data-var total-pool-balance uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps

;; Academic registry
(define-map academics
  principal
  {
    registered-at: uint,
    reputation-score: uint,
    total-votes-cast: uint,
    active: bool
  }
)

;; Proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    research-duration: uint,
    submitted-at: uint,
    voting-ends-at: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    status: (string-ascii 20),
    funds-claimed: bool
  }
)

;; Vote records
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voted-at: uint
  }
)

;; Milestones
(define-map milestones
  uint
  {
    proposal-id: uint,
    reporter: principal,
    description: (string-ascii 300),
    reported-at: uint
  }
)

;; Proposal milestones tracking
(define-map proposal-milestones
  uint
  (list 20 uint)
)

;; Pool contributions
(define-map contributions
  principal
  uint
)

;; Private Functions

(define-private (calculate-approval-rate (yes uint) (no uint))
  (if (is-eq (+ yes no) u0)
    u0
    (/ (* yes u100) (+ yes no))
  )
)

(define-private (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (<= burn-block-height (get voting-ends-at proposal))
        (is-eq (get status proposal) "active")
      )
    false
  )
)

(define-private (is-voting-ended (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (> burn-block-height (get voting-ends-at proposal))
    false
  )
)

(define-private (update-proposal-status (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (approval-rate (calculate-approval-rate (get yes-votes proposal) (get no-votes proposal)))
    )
    (if (>= approval-rate approval-threshold)
      (begin
        (map-set proposals proposal-id (merge proposal { status: "approved" }))
        (ok true)
      )
      (begin
        (map-set proposals proposal-id (merge proposal { status: "rejected" }))
        (ok false)
      )
    )
  )
)

;; Public Functions

;; Register as an academic voter
(define-public (register-academic)
  (let
    (
      (caller tx-sender)
      (existing (map-get? academics caller))
    )
    (asserts! (is-none existing) err-already-registered)
    (map-set academics caller {
      registered-at: burn-block-height,
      reputation-score: u0,
      total-votes-cast: u0,
      active: true
    })
    (var-set academic-counter (+ (var-get academic-counter) u1))
    (ok true)
  )
)

;; Submit a research funding proposal
(define-public (submit-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-amount uint)
  (research-duration uint)
  (voting-duration uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (voting-ends (+ burn-block-height voting-duration))
    )
    ;; Validation
    (asserts! (and (>= funding-amount min-funding-amount) (<= funding-amount max-funding-amount)) err-invalid-amount)
    (asserts! (and (>= voting-duration min-voting-period) (<= voting-duration max-voting-period)) err-invalid-duration)
    (asserts! (> research-duration u0) err-invalid-duration)
    
    ;; Create proposal
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      funding-amount: funding-amount,
      research-duration: research-duration,
      submitted-at: burn-block-height,
      voting-ends-at: voting-ends,
      yes-votes: u0,
      no-votes: u0,
      total-voters: u0,
      status: "active",
      funds-claimed: false
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (voter tx-sender)
      (academic (unwrap! (map-get? academics voter) err-not-registered))
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: voter }))
    )
    ;; Validations
    (asserts! (get active academic) err-not-registered)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-voting-active proposal-id) err-voting-closed)
    
    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: voter }
      { vote: vote-yes, voted-at: burn-block-height }
    )
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        yes-votes: (if vote-yes (+ (get yes-votes proposal) u1) (get yes-votes proposal)),
        no-votes: (if vote-yes (get no-votes proposal) (+ (get no-votes proposal) u1)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )
    
    ;; Update academic stats
    (map-set academics voter
      (merge academic {
        total-votes-cast: (+ (get total-votes-cast academic) u1),
        reputation-score: (+ (get reputation-score academic) u1)
      })
    )
    
    (ok true)
  )
)

;; Contribute funds to the pool
(define-public (contribute-to-pool (amount uint))
  (let
    (
      (contributor tx-sender)
      (current-contribution (default-to u0 (map-get? contributions contributor)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount contributor (as-contract tx-sender)))
    
    ;; Update contribution records
    (map-set contributions contributor (+ current-contribution amount))
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    
    (ok true)
  )
)

;; Finalize proposal voting
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-voting-ended proposal-id) err-voting-active)
    (asserts! (is-eq (get status proposal) "active") err-proposal-active)
    
    (update-proposal-status proposal-id)
  )
)

;; Claim approved funding
(define-public (claim-funds (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (funding-amount (get funding-amount proposal))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) "approved") err-not-approved)
    (asserts! (not (get funds-claimed proposal)) err-already-claimed)
    (asserts! (>= (var-get total-pool-balance) funding-amount) err-insufficient-funds)
    
    ;; Transfer funds
    (try! (as-contract (stx-transfer? funding-amount tx-sender (get proposer proposal))))
    
    ;; Update records
    (map-set proposals proposal-id (merge proposal { funds-claimed: true, status: "funded" }))
    (var-set total-pool-balance (- (var-get total-pool-balance) funding-amount))
    
    (ok true)
  )
)

;; Report research milestone
(define-public (report-milestone (proposal-id uint) (description (string-ascii 300)))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (milestone-id (+ (var-get milestone-counter) u1))
      (existing-milestones (default-to (list) (map-get? proposal-milestones proposal-id)))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) "funded") err-not-approved)
    
    ;; Create milestone
    (map-set milestones milestone-id {
      proposal-id: proposal-id,
      reporter: tx-sender,
      description: description,
      reported-at: burn-block-height
    })
    
    ;; Update proposal milestones
    (map-set proposal-milestones proposal-id (unwrap-panic (as-max-len? (append existing-milestones milestone-id) u20)))
    (var-set milestone-counter milestone-id)
    
    (ok milestone-id)
  )
)

;; Deactivate academic account
(define-public (deactivate-academic)
  (let
    (
      (academic (unwrap! (map-get? academics tx-sender) err-not-registered))
    )
    (asserts! (get active academic) err-not-registered)
    (map-set academics tx-sender (merge academic { active: false }))
    (ok true)
  )
)

;; Reactivate academic account
(define-public (reactivate-academic)
  (let
    (
      (academic (unwrap! (map-get? academics tx-sender) err-not-registered))
    )
    (map-set academics tx-sender (merge academic { active: true }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get academic information
(define-read-only (get-academic (academic principal))
  (ok (map-get? academics academic))
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get pool balance
(define-read-only (get-pool-balance)
  (ok (var-get total-pool-balance))
)

;; Get total proposals
(define-read-only (get-total-proposals)
  (ok (var-get proposal-counter))
)

;; Get total academics
(define-read-only (get-total-academics)
  (ok (var-get academic-counter))
)

;; Check if proposal is approved
(define-read-only (is-proposal-approved (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (is-eq (get status proposal) "approved"))
    (ok false)
  )
)

;; Get proposal approval rate
(define-read-only (get-approval-rate (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok (calculate-approval-rate (get yes-votes proposal) (get no-votes proposal)))
    err-not-found
  )
)

;; Get contribution amount
(define-read-only (get-contribution (contributor principal))
  (ok (default-to u0 (map-get? contributions contributor)))
)

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
  (ok (map-get? milestones milestone-id))
)

;; Get proposal milestones
(define-read-only (get-proposal-milestones (proposal-id uint))
  (ok (map-get? proposal-milestones proposal-id))
)

;; Check if voting is active
(define-read-only (check-voting-active (proposal-id uint))
  (ok (is-voting-active proposal-id))
)

;; Get contract info
(define-read-only (get-contract-info)
  (ok {
    total-proposals: (var-get proposal-counter),
    total-academics: (var-get academic-counter),
    pool-balance: (var-get total-pool-balance),
    total-milestones: (var-get milestone-counter)
  })
)

;; title: research-funding-pool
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

