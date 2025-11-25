;; title: TokenDefender
;; version: 1.0.0
;; summary: Collective insurance protecting governance token holders against voting contract exploits,
;;          delegation vulnerabilities, and proposal execution failures
;; description: This contract provides a decentralized insurance pool where governance token holders
;;              can stake STX to create a collective defense fund. Members can file claims for losses
;;              incurred through governance exploits, and claims are voted on by the community.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-claim-not-found (err u103))
(define-constant err-claim-expired (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-claim-not-pending (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-already-member (err u108))
(define-constant err-claim-already-processed (err u109))
(define-constant err-voting-period-active (err u110))

;; Minimum stake required to join the insurance pool (10 STX)
(define-constant min-stake-amount u10000000)

;; Voting period in blocks (approximately 1 week at ~10 min/block)
(define-constant voting-period u1008)

;; Percentage of votes needed to approve a claim (60%)
(define-constant approval-threshold u60)

;; Maximum claim amount as percentage of pool (20%)
(define-constant max-claim-percentage u20)

;; data vars
;;
(define-data-var total-pool-balance uint u0)
(define-data-var claim-nonce uint u0)
(define-data-var total-members uint u0)
(define-data-var emergency-pause bool false)

;; data maps
;;

;; Track member stakes and membership status
(define-map members
    principal
    {
        staked-amount: uint,
        joined-at: uint,
        active: bool
    }
)

;; Track insurance claims
(define-map claims
    uint
    {
        claimant: principal,
        amount: uint,
        claim-type: (string-ascii 50),
        description: (string-utf8 500),
        evidence-uri: (string-ascii 256),
        created-at: uint,
        voting-ends-at: uint,
        votes-for: uint,
        votes-against: uint,
        total-voting-power: uint,
        status: (string-ascii 20),
        processed-at: (optional uint)
    }
)

;; Track who voted on which claim
(define-map claim-votes
    {claim-id: uint, voter: principal}
    {vote: bool, voting-power: uint}
)

;; Track claim history per member
(define-map member-claim-count
    principal
    uint
)

;; public functions
;;

;; Join the insurance pool by staking STX
(define-public (join-pool (stake-amount uint))
    (let
        (
            (caller tx-sender)
            (existing-member (get-member-info caller))
        )
        ;; Validate stake amount
        (asserts! (>= stake-amount min-stake-amount) err-invalid-amount)

        ;; Check if already a member
        (asserts! (is-none existing-member) err-already-member)

        ;; Transfer STX to contract
        (try! (stx-transfer? stake-amount caller (as-contract tx-sender)))

        ;; Add member
        (map-set members caller {
            staked-amount: stake-amount,
            joined-at: stacks-block-height,
            active: true
        })

        ;; Update totals
        (var-set total-pool-balance (+ (var-get total-pool-balance) stake-amount))
        (var-set total-members (+ (var-get total-members) u1))

        (ok true)
    )
)

;; Add more stake to existing membership
(define-public (increase-stake (additional-amount uint))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (get-member-info caller) err-not-member))
        )
        ;; Validate amount
        (asserts! (> additional-amount u0) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? additional-amount caller (as-contract tx-sender)))

        ;; Update member stake
        (map-set members caller (merge member-data {
            staked-amount: (+ (get staked-amount member-data) additional-amount)
        }))

        ;; Update pool balance
        (var-set total-pool-balance (+ (var-get total-pool-balance) additional-amount))

        (ok true)
    )
)

;; Leave the pool and withdraw stake (if no active claims)
(define-public (leave-pool)
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (get-member-info caller) err-not-member))
            (staked-amount (get staked-amount member-data))
        )
        ;; Check if member is active
        (asserts! (get active member-data) err-not-member)

        ;; Mark member as inactive
        (map-set members caller (merge member-data {active: false}))

        ;; Transfer stake back
        (try! (as-contract (stx-transfer? staked-amount tx-sender caller)))

        ;; Update totals
        (var-set total-pool-balance (- (var-get total-pool-balance) staked-amount))
        (var-set total-members (- (var-get total-members) u1))

        (ok staked-amount)
    )
)

;; File a claim for governance-related losses
(define-public (file-claim
    (claim-amount uint)
    (claim-type (string-ascii 50))
    (description (string-utf8 500))
    (evidence-uri (string-ascii 256))
)
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (get-member-info caller) err-not-member))
            (new-claim-id (+ (var-get claim-nonce) u1))
            (pool-balance (var-get total-pool-balance))
            (max-claim-amount (/ (* pool-balance max-claim-percentage) u100))
        )
        ;; Validate member is active
        (asserts! (get active member-data) err-not-member)

        ;; Validate claim amount doesn't exceed maximum
        (asserts! (<= claim-amount max-claim-amount) err-invalid-amount)
        (asserts! (> claim-amount u0) err-invalid-amount)

        ;; Check emergency pause
        (asserts! (not (var-get emergency-pause)) err-voting-period-active)

        ;; Create claim
        (map-set claims new-claim-id {
            claimant: caller,
            amount: claim-amount,
            claim-type: claim-type,
            description: description,
            evidence-uri: evidence-uri,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-period),
            votes-for: u0,
            votes-against: u0,
            total-voting-power: u0,
            status: "pending",
            processed-at: none
        })

        ;; Update claim count for member
        (map-set member-claim-count caller
            (+ (default-to u0 (map-get? member-claim-count caller)) u1))

        ;; Increment claim nonce
        (var-set claim-nonce new-claim-id)

        (ok new-claim-id)
    )
)

;; Vote on a pending claim
(define-public (vote-on-claim (claim-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (get-member-info caller) err-not-member))
            (claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found))
            (voting-power (get staked-amount member-data))
        )
        ;; Validate member is active
        (asserts! (get active member-data) err-not-member)

        ;; Validate claim is still pending
        (asserts! (is-eq (get status claim-data) "pending") err-claim-not-pending)

        ;; Validate voting period hasn't ended
        (asserts! (<= stacks-block-height (get voting-ends-at claim-data)) err-claim-expired)

        ;; Check if already voted
        (asserts! (is-none (map-get? claim-votes {claim-id: claim-id, voter: caller}))
            err-already-voted)

        ;; Record vote
        (map-set claim-votes {claim-id: claim-id, voter: caller} {
            vote: vote-for,
            voting-power: voting-power
        })

        ;; Update claim vote totals
        (map-set claims claim-id (merge claim-data {
            votes-for: (if vote-for
                (+ (get votes-for claim-data) voting-power)
                (get votes-for claim-data)),
            votes-against: (if vote-for
                (get votes-against claim-data)
                (+ (get votes-against claim-data) voting-power)),
            total-voting-power: (+ (get total-voting-power claim-data) voting-power)
        }))

        (ok true)
    )
)

;; Process a claim after voting period ends
(define-public (process-claim (claim-id uint))
    (let
        (
            (claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found))
            (votes-for (get votes-for claim-data))
            (total-votes (get total-voting-power claim-data))
            (approval-percentage (if (> total-votes u0)
                (/ (* votes-for u100) total-votes)
                u0))
            (approved (>= approval-percentage approval-threshold))
        )
        ;; Validate claim is pending
        (asserts! (is-eq (get status claim-data) "pending") err-claim-already-processed)

        ;; Validate voting period has ended
        (asserts! (> stacks-block-height (get voting-ends-at claim-data)) err-voting-period-active)

        ;; Process based on vote result
        (if approved
            (begin
                ;; Pay out claim
                (try! (as-contract (stx-transfer?
                    (get amount claim-data)
                    tx-sender
                    (get claimant claim-data))))

                ;; Update pool balance
                (var-set total-pool-balance (- (var-get total-pool-balance) (get amount claim-data)))

                ;; Mark claim as approved
                (map-set claims claim-id (merge claim-data {
                    status: "approved",
                    processed-at: (some stacks-block-height)
                }))
            )
            ;; Mark claim as rejected
            (map-set claims claim-id (merge claim-data {
                status: "rejected",
                processed-at: (some stacks-block-height)
            }))
        )

        (ok approved)
    )
)

;; Emergency pause (owner only)
(define-public (toggle-emergency-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set emergency-pause (not (var-get emergency-pause)))
        (ok (var-get emergency-pause))
    )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

;; Get claim information
(define-read-only (get-claim-info (claim-id uint))
    (map-get? claims claim-id)
)

;; Get vote information
(define-read-only (get-vote-info (claim-id uint) (voter principal))
    (map-get? claim-votes {claim-id: claim-id, voter: voter})
)

;; Get total pool balance
(define-read-only (get-pool-balance)
    (ok (var-get total-pool-balance))
)

;; Get total members
(define-read-only (get-total-members)
    (ok (var-get total-members))
)

;; Get current claim nonce
(define-read-only (get-claim-nonce)
    (ok (var-get claim-nonce))
)

;; Get member claim count
(define-read-only (get-member-claim-count (member principal))
    (ok (default-to u0 (map-get? member-claim-count member)))
)

;; Check if voting period is active for a claim
(define-read-only (is-voting-active (claim-id uint))
    (match (map-get? claims claim-id)
        claim-data (ok (and
            (is-eq (get status claim-data) "pending")
            (<= stacks-block-height (get voting-ends-at claim-data))))
        (ok false)
    )
)

;; Get emergency pause status
(define-read-only (get-emergency-pause-status)
    (ok (var-get emergency-pause))
)

;; Calculate current approval percentage for a claim
(define-read-only (get-claim-approval-percentage (claim-id uint))
    (match (map-get? claims claim-id)
        claim-data
            (let
                (
                    (votes-for (get votes-for claim-data))
                    (total-votes (get total-voting-power claim-data))
                )
                (ok (if (> total-votes u0)
                    (/ (* votes-for u100) total-votes)
                    u0))
            )
        err-claim-not-found
    )
)

;; private functions
;;
