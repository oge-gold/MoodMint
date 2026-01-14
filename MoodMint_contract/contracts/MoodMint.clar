;; title: MoodMint
;; version: 1.0.0
;; summary: Emotion AI protocol for minting synthetic tokens tied to sentiment analytics
;; description: MoodMint enables the creation and management of emotion-linked synthetic tokens,
;;              providing infrastructure for affective computing and emotional data analytics.

;; ==========================================
;; TRAITS
;; ==========================================

;; ==========================================
;; TOKEN DEFINITIONS
;; ==========================================

;; Define the fungible token for MoodMint ecosystem
(define-fungible-token mood-token)

;; Define NFT for unique emotional data badges
(define-non-fungible-token mood-badge uint)

;; ==========================================
;; CONSTANTS
;; ==========================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_SENTIMENT (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_ALREADY_REGISTERED (err u104))
(define-constant ERR_NOT_REGISTERED (err u105))
(define-constant ERR_BADGE_EXISTS (err u106))
(define-constant ERR_BADGE_NOT_FOUND (err u107))
(define-constant ERR_COOLDOWN_ACTIVE (err u108))
(define-constant ERR_INVALID_ORACLE (err u109))

;; Sentiment range constants (0-100 scale)
(define-constant SENTIMENT_MIN u0)
(define-constant SENTIMENT_MAX u100)
(define-constant NEUTRAL_SENTIMENT u50)

;; Token economics
(define-constant BASE_MINT_AMOUNT u1000000) ;; Base tokens per mint (1 MOOD with 6 decimals)
(define-constant SENTIMENT_MULTIPLIER u100) ;; Multiplier for sentiment-based rewards
(define-constant MINT_COOLDOWN_BLOCKS u144) ;; ~24 hours at 10-min blocks

;; ==========================================
;; DATA VARIABLES
;; ==========================================

;; Global protocol state
(define-data-var total-mints uint u0)
(define-data-var total-participants uint u0)
(define-data-var protocol-paused bool false)
(define-data-var next-badge-id uint u1)
(define-data-var global-sentiment-aggregate uint u50)
(define-data-var sentiment-data-points uint u0)

;; Oracle configuration
(define-data-var authorized-oracle (optional principal) none)

;; ==========================================
;; DATA MAPS
;; ==========================================

;; User profile tracking emotional data
(define-map user-profiles
    principal
    {
        registered-at: uint,
        total-mints: uint,
        last-mint-block: uint,
        sentiment-history-avg: uint,
        badges-earned: uint
    }
)

;; Sentiment records for each mint
(define-map sentiment-records
    { user: principal, mint-id: uint }
    {
        sentiment-score: uint,
        block-height: uint,
        tokens-minted: uint,
        data-hash: (buff 32)
    }
)

;; Badge metadata
(define-map badge-metadata
    uint
    {
        owner: principal,
        sentiment-type: (string-ascii 20),
        minted-at: uint,
        sentiment-score: uint
    }
)

;; Whitelisted data providers
(define-map data-providers
    principal
    {
        active: bool,
        submissions: uint,
        reputation-score: uint
    }
)

;; ==========================================
;; PRIVATE FUNCTIONS
;; ==========================================

;; Calculate mint amount based on sentiment score
(define-private (calculate-mint-amount (sentiment uint))
    (let (
        (deviation (if (> sentiment NEUTRAL_SENTIMENT)
                       (- sentiment NEUTRAL_SENTIMENT)
                       (- NEUTRAL_SENTIMENT sentiment)))
        (bonus (* deviation SENTIMENT_MULTIPLIER))
    )
        (+ BASE_MINT_AMOUNT bonus)
    )
)

;; Determine sentiment category
(define-private (get-sentiment-category (score uint))
    (if (<= score u20)
        "very-negative"
        (if (<= score u40)
            "negative"
            (if (<= score u60)
                "neutral"
                (if (<= score u80)
                    "positive"
                    "very-positive"
                )
            )
        )
    )
)

;; Update global sentiment aggregate
(define-private (update-global-sentiment (new-sentiment uint))
    (let (
        (current-aggregate (var-get global-sentiment-aggregate))
        (current-count (var-get sentiment-data-points))
        (new-count (+ current-count u1))
        (new-aggregate (/ (+ (* current-aggregate current-count) new-sentiment) new-count))
    )
        (var-set global-sentiment-aggregate new-aggregate)
        (var-set sentiment-data-points new-count)
    )
)

;; Check if user can mint (cooldown expired)
(define-private (can-mint (user principal))
    (match (map-get? user-profiles user)
        profile (>= (- stacks-block-height (get last-mint-block profile)) MINT_COOLDOWN_BLOCKS)
        true
    )
)

;; ==========================================
;; PUBLIC FUNCTIONS
;; ==========================================

;; Register as a participant in the MoodMint ecosystem
(define-public (register-user)
    (let (
        (caller tx-sender)
    )
        (asserts! (is-none (map-get? user-profiles caller)) ERR_ALREADY_REGISTERED)
        (asserts! (not (var-get protocol-paused)) ERR_NOT_AUTHORIZED)

        (map-set user-profiles caller {
            registered-at: stacks-block-height,
            total-mints: u0,
            last-mint-block: u0,
            sentiment-history-avg: NEUTRAL_SENTIMENT,
            badges-earned: u0
        })

        (var-set total-participants (+ (var-get total-participants) u1))
        (ok true)
    )
)

;; Mint mood tokens based on sentiment score
(define-public (mint-mood-tokens (sentiment-score uint) (data-hash (buff 32)))
    (let (
        (caller tx-sender)
        (user-profile (unwrap! (map-get? user-profiles caller) ERR_NOT_REGISTERED))
        (mint-amount (calculate-mint-amount sentiment-score))
        (new-mint-count (+ (get total-mints user-profile) u1))
        (current-avg (get sentiment-history-avg user-profile))
        (new-avg (/ (+ (* current-avg (get total-mints user-profile)) sentiment-score) new-mint-count))
    )
        ;; Validations
        (asserts! (not (var-get protocol-paused)) ERR_NOT_AUTHORIZED)
        (asserts! (<= sentiment-score SENTIMENT_MAX) ERR_INVALID_SENTIMENT)
        (asserts! (can-mint caller) ERR_COOLDOWN_ACTIVE)

        ;; Mint tokens to user
        (try! (ft-mint? mood-token mint-amount caller))

        ;; Update user profile
        (map-set user-profiles caller (merge user-profile {
            total-mints: new-mint-count,
            last-mint-block: stacks-block-height,
            sentiment-history-avg: new-avg
        }))

        ;; Record sentiment data
        (map-set sentiment-records
            { user: caller, mint-id: new-mint-count }
            {
                sentiment-score: sentiment-score,
                block-height: stacks-block-height,
                tokens-minted: mint-amount,
                data-hash: data-hash
            }
        )

        ;; Update global metrics
        (var-set total-mints (+ (var-get total-mints) u1))
        (update-global-sentiment sentiment-score)

        (ok mint-amount)
    )
)

;; Mint a mood badge NFT for achieving sentiment milestones
(define-public (mint-mood-badge (sentiment-type (string-ascii 20)))
    (let (
        (caller tx-sender)
        (user-profile (unwrap! (map-get? user-profiles caller) ERR_NOT_REGISTERED))
        (badge-id (var-get next-badge-id))
        (user-sentiment (get sentiment-history-avg user-profile))
    )
        (asserts! (not (var-get protocol-paused)) ERR_NOT_AUTHORIZED)
        (asserts! (>= (get total-mints user-profile) u5) ERR_NOT_AUTHORIZED)

        ;; Mint NFT badge
        (try! (nft-mint? mood-badge badge-id caller))

        ;; Store badge metadata
        (map-set badge-metadata badge-id {
            owner: caller,
            sentiment-type: sentiment-type,
            minted-at: stacks-block-height,
            sentiment-score: user-sentiment
        })

        ;; Update counters
        (var-set next-badge-id (+ badge-id u1))
        (map-set user-profiles caller (merge user-profile {
            badges-earned: (+ (get badges-earned user-profile) u1)
        }))

        (ok badge-id)
    )
)

;; Transfer mood tokens
(define-public (transfer-mood (amount uint) (recipient principal))
    (let (
        (caller tx-sender)
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR_NOT_AUTHORIZED)

        (ft-transfer? mood-token amount caller recipient)
    )
)

;; Transfer mood badge NFT
(define-public (transfer-badge (badge-id uint) (recipient principal))
    (let (
        (caller tx-sender)
        (badge-info (unwrap! (map-get? badge-metadata badge-id) ERR_BADGE_NOT_FOUND))
    )
        (asserts! (is-eq (get owner badge-info) caller) ERR_NOT_AUTHORIZED)

        ;; Transfer NFT
        (try! (nft-transfer? mood-badge badge-id caller recipient))

        ;; Update metadata
        (map-set badge-metadata badge-id (merge badge-info {
            owner: recipient
        }))

        (ok true)
    )
)

;; Register as a data provider
(define-public (register-data-provider)
    (let (
        (caller tx-sender)
    )
        (asserts! (is-none (map-get? data-providers caller)) ERR_ALREADY_REGISTERED)

        (map-set data-providers caller {
            active: true,
            submissions: u0,
            reputation-score: u50
        })

        (ok true)
    )
)

;; Submit sentiment data as a provider (oracle pattern)
(define-public (submit-sentiment-data (user principal) (sentiment-score uint) (data-hash (buff 32)))
    (let (
        (caller tx-sender)
        (provider-info (unwrap! (map-get? data-providers caller) ERR_NOT_AUTHORIZED))
    )
        (asserts! (get active provider-info) ERR_NOT_AUTHORIZED)
        (asserts! (<= sentiment-score SENTIMENT_MAX) ERR_INVALID_SENTIMENT)

        ;; Update provider stats
        (map-set data-providers caller (merge provider-info {
            submissions: (+ (get submissions provider-info) u1)
        }))

        ;; Update global sentiment
        (update-global-sentiment sentiment-score)

        (ok true)
    )
)

;; Burn mood tokens
(define-public (burn-mood-tokens (amount uint))
    (let (
        (caller tx-sender)
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (ft-burn? mood-token amount caller)
    )
)

;; ==========================================
;; ADMIN FUNCTIONS
;; ==========================================

;; Pause/unpause protocol
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Set authorized oracle
(define-public (set-authorized-oracle (oracle (optional principal)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set authorized-oracle oracle)
        (ok true)
    )
)

;; Deactivate data provider
(define-public (deactivate-provider (provider principal))
    (let (
        (provider-info (unwrap! (map-get? data-providers provider) ERR_NOT_REGISTERED))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)

        (map-set data-providers provider (merge provider-info {
            active: false
        }))

        (ok true)
    )
)

;; ==========================================
;; READ-ONLY FUNCTIONS
;; ==========================================

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Get token balance
(define-read-only (get-mood-balance (user principal))
    (ft-get-balance mood-token user)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ft-get-supply mood-token)
)

;; Get sentiment record
(define-read-only (get-sentiment-record (user principal) (mint-id uint))
    (map-get? sentiment-records { user: user, mint-id: mint-id })
)

;; Get badge metadata
(define-read-only (get-badge-info (badge-id uint))
    (map-get? badge-metadata badge-id)
)

;; Get badge owner
(define-read-only (get-badge-owner (badge-id uint))
    (nft-get-owner? mood-badge badge-id)
)

;; Get global protocol stats
(define-read-only (get-protocol-stats)
    {
        total-mints: (var-get total-mints),
        total-participants: (var-get total-participants),
        global-sentiment: (var-get global-sentiment-aggregate),
        sentiment-data-points: (var-get sentiment-data-points),
        protocol-paused: (var-get protocol-paused),
        next-badge-id: (var-get next-badge-id)
    }
)

;; Get data provider info
(define-read-only (get-data-provider (provider principal))
    (map-get? data-providers provider)
)

;; Check if user is registered
(define-read-only (is-registered (user principal))
    (is-some (map-get? user-profiles user))
)

;; Check if user can mint (cooldown check)
(define-read-only (check-can-mint (user principal))
    (can-mint user)
)

;; Calculate potential mint amount for a sentiment score
(define-read-only (preview-mint-amount (sentiment-score uint))
    (if (<= sentiment-score SENTIMENT_MAX)
        (ok (calculate-mint-amount sentiment-score))
        ERR_INVALID_SENTIMENT
    )
)

;; Get sentiment category label
(define-read-only (get-sentiment-label (score uint))
    (if (<= score SENTIMENT_MAX)
        (ok (get-sentiment-category score))
        ERR_INVALID_SENTIMENT
    )
)
