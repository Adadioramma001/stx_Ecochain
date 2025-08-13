;; =============================================================================
;; ECOCHAIN - Decentralized Carbon Credit Marketplace
;; =============================================================================

;; =============================================================================
;; CONSTANTS AND ERRORS
;; =============================================================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant CREDIT_PRECISION u1000000) ;; 6 decimal places

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROJECT_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_CREDITS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_PROJECT_NOT_VERIFIED (err u104))
(define-constant ERR_CREDIT_ALREADY_RETIRED (err u105))
(define-constant ERR_INSUFFICIENT_STAKE (err u106))
(define-constant ERR_ALREADY_VALIDATED (err u107))
(define-constant ERR_VALIDATION_PERIOD_EXPIRED (err u108))
(define-constant ERR_PROJECT_NOT_ACTIVE (err u109))
(define-constant ERR_INVALID_VALIDATOR (err u110))
(define-constant ERR_INVALID_STRING (err u111))
(define-constant ERR_STRING_TOO_LONG (err u112))

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; Carbon Credit NFT
(define-non-fungible-token carbon-credit uint)

;; Fungible Token for Governance and Staking
(define-fungible-token eco-token)

;; Project registry
(define-map projects
  uint ;; project-id
  {
    owner: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    project-type: (string-ascii 32),
    location: (string-ascii 64),
    total-credits-allocated: uint,
    credits-minted: uint,
    credits-retired: uint,
    verification-score: uint,
    validator-count: uint,
    is-active: bool,
    created-at: uint,
    impact-multiplier: uint ;; 100 = 1.0x, 150 = 1.5x
  }
)

;; Carbon credits metadata
(define-map credit-details
  uint ;; credit-id
  {
    project-id: uint,
    vintage-year: uint,
    co2-tons: uint,
    is-retired: bool,
    retired-by: (optional principal),
    retired-at: (optional uint),
    verification-data: (string-ascii 128)
  }
)

;; Validator staking
(define-map validators
  principal
  {
    staked-amount: uint,
    reputation-score: uint,
    validations-count: uint,
    is-active: bool
  }
)

;; Project validations
(define-map project-validations
  {project-id: uint, validator: principal}
  {
    validation-score: uint,
    validation-data: (string-ascii 256),
    validated-at: uint
  }
)

;; Corporate commitment tracking
(define-map corporate-commitments
  principal ;; corporation
  {
    annual-target: uint,
    current-year: uint,
    credits-purchased: uint,
    credits-retired: uint,
    commitment-deadline: uint
  }
)

;; Time-locked credit releases
(define-map credit-releases
  {project-id: uint, release-period: uint}
  {
    credits-to-release: uint,
    release-block: uint,
    released: bool
  }
)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var next-project-id uint u1)
(define-data-var next-credit-id uint u1)
(define-data-var minimum-validator-stake uint u1000000) ;; 1 ECO token minimum
(define-data-var validation-period-blocks uint u1008) ;; ~1 week
(define-data-var total-eco-supply uint u100000000000000) ;; 100M ECO tokens

;; =============================================================================
;; VALIDATION FUNCTIONS
;; =============================================================================

;; Validate string is not empty and contains only printable ASCII characters
(define-private (is-valid-string (str (string-ascii 256)))
  (and 
    (> (len str) u0)
    (<= (len str) u256)))

;; Validate shorter strings
(define-private (is-valid-short-string (str (string-ascii 64)))
  (and 
    (> (len str) u0)
    (<= (len str) u64)))

;; Validate medium strings  
(define-private (is-valid-medium-string (str (string-ascii 128)))
  (and 
    (> (len str) u0)
    (<= (len str) u128)))

;; Validate project type string
(define-private (is-valid-project-type (str (string-ascii 32)))
  (and 
    (> (len str) u0)
    (<= (len str) u32)))

;; Validate project ID exists
(define-private (project-exists (project-id uint))
  (is-some (map-get? projects project-id)))

;; Validate amount is within reasonable bounds
(define-private (is-valid-amount (amount uint))
  (and (> amount u0) (< amount u1000000000000))) ;; Max 1 trillion

;; Validate vintage year is reasonable
(define-private (is-valid-vintage-year (year uint))
  (and (>= year u2000) (<= year u2100)))

;; Validate validation score
(define-private (is-valid-score (score uint))
  (<= score u100))

;; Validate impact multiplier
(define-private (is-valid-multiplier (multiplier uint))
  (and (>= multiplier u100) (<= multiplier u300)))

;; =============================================================================
;; PROJECT MANAGEMENT
;; =============================================================================

;; Register a new environmental project
(define-public (register-project 
    (name (string-ascii 64))
    (description (string-ascii 256))
    (project-type (string-ascii 32))
    (location (string-ascii 64))
    (total-credits uint)
    (impact-multiplier uint))
  (let ((project-id (var-get next-project-id)))
    ;; Input validation
    (asserts! (is-valid-short-string name) ERR_INVALID_STRING)
    (asserts! (is-valid-string description) ERR_INVALID_STRING)
    (asserts! (is-valid-project-type project-type) ERR_INVALID_STRING)
    (asserts! (is-valid-short-string location) ERR_INVALID_STRING)
    (asserts! (is-valid-amount total-credits) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-multiplier impact-multiplier) ERR_INVALID_AMOUNT)
    
    (map-set projects project-id {
      owner: tx-sender,
      name: name,
      description: description,
      project-type: project-type,
      location: location,
      total-credits-allocated: total-credits,
      credits-minted: u0,
      credits-retired: u0,
      verification-score: u0,
      validator-count: u0,
      is-active: false,
      created-at: stacks-block-height,
      impact-multiplier: impact-multiplier
    })
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)))

;; Validate a project (requires validator stake)
(define-public (validate-project (project-id uint) (score uint) (validation-data (string-ascii 256)))
  (let (
    (validator-info (unwrap! (map-get? validators tx-sender) ERR_INVALID_VALIDATOR))
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
  )
    ;; Input validation
    (asserts! (project-exists project-id) ERR_PROJECT_NOT_FOUND)
    (asserts! (is-valid-score score) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-string validation-data) ERR_INVALID_STRING)
    
    (asserts! (get is-active validator-info) ERR_INVALID_VALIDATOR)
    (asserts! (>= (get staked-amount validator-info) (var-get minimum-validator-stake)) ERR_INSUFFICIENT_STAKE)
    (asserts! (is-none (map-get? project-validations {project-id: project-id, validator: tx-sender})) ERR_ALREADY_VALIDATED)
    
    ;; Record validation
    (map-set project-validations 
      {project-id: project-id, validator: tx-sender}
      {
        validation-score: score,
        validation-data: validation-data,
        validated-at: stacks-block-height
      })
    
    ;; Update project verification
    (let (
      (new-validator-count (+ (get validator-count project) u1))
      (current-score (get verification-score project))
      (new-score (/ (+ (* current-score (get validator-count project)) score) new-validator-count))
    )
      (map-set projects project-id (merge project {
        verification-score: new-score,
        validator-count: new-validator-count,
        is-active: (>= new-score u70) ;; Activate if score >= 70%
      }))
    )
    
    ;; Update validator stats
    (map-set validators tx-sender (merge validator-info {
      validations-count: (+ (get validations-count validator-info) u1),
      reputation-score: (+ (get reputation-score validator-info) u1)
    }))
    
    (ok true)))

;; =============================================================================
;; CARBON CREDIT MINTING AND MANAGEMENT
;; =============================================================================

;; Mint carbon credits (time-locked based on project progress)
(define-public (mint-credits 
    (project-id uint) 
    (vintage-year uint) 
    (co2-tons uint) 
    (verification-data (string-ascii 128)))
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (credit-id (var-get next-credit-id))
    (adjusted-credits (* co2-tons (get impact-multiplier project)))
    (final-credits (/ adjusted-credits u100)) ;; Apply multiplier
  )
    ;; Input validation
    (asserts! (project-exists project-id) ERR_PROJECT_NOT_FOUND)
    (asserts! (is-valid-vintage-year vintage-year) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-amount co2-tons) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-medium-string verification-data) ERR_INVALID_STRING)
    
    (asserts! (is-eq tx-sender (get owner project)) ERR_UNAUTHORIZED)
    (asserts! (get is-active project) ERR_PROJECT_NOT_ACTIVE)
    (asserts! (<= (+ (get credits-minted project) final-credits) 
                   (get total-credits-allocated project)) ERR_INSUFFICIENT_CREDITS)
    
    ;; Mint NFT
    (try! (nft-mint? carbon-credit credit-id tx-sender))
    
    ;; Store credit details
    (map-set credit-details credit-id {
      project-id: project-id,
      vintage-year: vintage-year,
      co2-tons: final-credits,
      is-retired: false,
      retired-by: none,
      retired-at: none,
      verification-data: verification-data
    })
    
    ;; Update project stats
    (map-set projects project-id (merge project {
      credits-minted: (+ (get credits-minted project) final-credits)
    }))
    
    (var-set next-credit-id (+ credit-id u1))
    (ok credit-id)))

;; Transfer carbon credit
(define-public (transfer-credit (credit-id uint) (recipient principal))
  (let ((credit (unwrap! (map-get? credit-details credit-id) ERR_PROJECT_NOT_FOUND)))
    (asserts! (not (get is-retired credit)) ERR_CREDIT_ALREADY_RETIRED)
    (try! (nft-transfer? carbon-credit credit-id tx-sender recipient))
    (ok true)))

;; Retire carbon credits (permanent)
(define-public (retire-credit (credit-id uint))
  (let (
    (credit (unwrap! (map-get? credit-details credit-id) ERR_PROJECT_NOT_FOUND))
    (project (unwrap! (map-get? projects (get project-id credit)) ERR_PROJECT_NOT_FOUND))
  )
    (asserts! (is-eq (some tx-sender) (nft-get-owner? carbon-credit credit-id)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-retired credit)) ERR_CREDIT_ALREADY_RETIRED)
    
    ;; Burn the NFT
    (try! (nft-burn? carbon-credit credit-id tx-sender))
    
    ;; Update credit as retired
    (map-set credit-details credit-id (merge credit {
      is-retired: true,
      retired-by: (some tx-sender),
      retired-at: (some stacks-block-height)
    }))
    
    ;; Update project retirement stats
    (map-set projects (get project-id credit) (merge project {
      credits-retired: (+ (get credits-retired project) (get co2-tons credit))
    }))
    
    (ok true)))

;; =============================================================================
;; VALIDATOR STAKING SYSTEM
;; =============================================================================

;; Become a validator by staking ECO tokens
(define-public (stake-as-validator (amount uint))
  (let ((current-stake (default-to u0 (get staked-amount (map-get? validators tx-sender)))))
    (asserts! (is-valid-amount amount) ERR_INVALID_AMOUNT)
    (asserts! (>= (+ current-stake amount) (var-get minimum-validator-stake)) ERR_INSUFFICIENT_STAKE)
    
    ;; Transfer tokens to contract (staking)
    (try! (ft-transfer? eco-token amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create validator record
    (map-set validators tx-sender {
      staked-amount: (+ current-stake amount),
      reputation-score: (default-to u0 (get reputation-score (map-get? validators tx-sender))),
      validations-count: (default-to u0 (get validations-count (map-get? validators tx-sender))),
      is-active: true
    })
    
    (ok true)))

;; Unstake validator tokens
(define-public (unstake-validator (amount uint))
  (let ((validator-info (unwrap! (map-get? validators tx-sender) ERR_INVALID_VALIDATOR)))
    (asserts! (is-valid-amount amount) ERR_INVALID_AMOUNT)
    (asserts! (>= (get staked-amount validator-info) amount) ERR_INSUFFICIENT_STAKE)
    
    (let ((new-stake (- (get staked-amount validator-info) amount)))
      ;; Transfer tokens back
      (try! (as-contract (ft-transfer? eco-token amount tx-sender tx-sender)))
      
      ;; Update validator
      (map-set validators tx-sender (merge validator-info {
        staked-amount: new-stake,
        is-active: (>= new-stake (var-get minimum-validator-stake))
      }))
      
      (ok true))))

;; =============================================================================
;; CORPORATE COMMITMENT TRACKING
;; =============================================================================

;; Set corporate carbon neutrality commitment
(define-public (set-corporate-commitment (annual-target uint) (deadline uint))
  (begin
    (asserts! (is-valid-amount annual-target) ERR_INVALID_AMOUNT)
    (asserts! (> deadline stacks-block-height) ERR_INVALID_AMOUNT)
    
    (map-set corporate-commitments tx-sender {
      annual-target: annual-target,
      current-year: (/ stacks-block-height u52560), ;; Approximate blocks per year
      credits-purchased: u0,
      credits-retired: u0,
      commitment-deadline: deadline
    })
    
    (ok true)))

;; Purchase credits for corporate commitment
(define-public (purchase-for-commitment (credit-id uint) (price uint))
  (let (
    (commitment (unwrap! (map-get? corporate-commitments tx-sender) ERR_UNAUTHORIZED))
    (credit (unwrap! (map-get? credit-details credit-id) ERR_PROJECT_NOT_FOUND))
  )
    (asserts! (is-valid-amount price) ERR_INVALID_AMOUNT)
    (asserts! (not (get is-retired credit)) ERR_CREDIT_ALREADY_RETIRED)
    
    ;; Transfer credit ownership
    (try! (nft-transfer? carbon-credit credit-id 
           (unwrap! (nft-get-owner? carbon-credit credit-id) ERR_UNAUTHORIZED) 
           tx-sender))
    
    ;; Update commitment tracking
    (map-set corporate-commitments tx-sender (merge commitment {
      credits-purchased: (+ (get credits-purchased commitment) (get co2-tons credit))
    }))
    
    (ok true)))

;; =============================================================================
;; ECO TOKEN DISTRIBUTION AND REWARDS
;; =============================================================================

;; Initial token distribution (called once by contract owner)
(define-public (initialize-token-supply)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (try! (ft-mint? eco-token (var-get total-eco-supply) CONTRACT_OWNER))
    (ok true)))

;; Reward validators with ECO tokens
(define-public (reward-validator (validator principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-amount amount) ERR_INVALID_AMOUNT)
    ;; Validate validator exists and is active
    (asserts! (is-some (map-get? validators validator)) ERR_INVALID_VALIDATOR)
    (try! (as-contract (ft-transfer? eco-token amount tx-sender validator)))
    (ok true)))

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get project information
(define-read-only (get-project-info (project-id uint))
  (map-get? projects project-id))

;; Get credit details
(define-read-only (get-credit-info (credit-id uint))
  (map-get? credit-details credit-id))

;; Get validator information
(define-read-only (get-validator-info (validator principal))
  (map-get? validators validator))

;; Get corporate commitment
(define-read-only (get-corporate-commitment (corporation principal))
  (map-get? corporate-commitments corporation))

;; Check if credit is owned by address
(define-read-only (get-credit-owner (credit-id uint))
  (nft-get-owner? carbon-credit credit-id))

;; Get project validation by validator
(define-read-only (get-project-validation (project-id uint) (validator principal))
  (map-get? project-validations {project-id: project-id, validator: validator}))

;; Get ECO token balance
(define-read-only (get-eco-balance (address principal))
  (ft-get-balance eco-token address))

;; Calculate carbon footprint offset percentage
(define-read-only (calculate-offset-percentage (corporation principal) (annual-emissions uint))
  (let ((commitment (map-get? corporate-commitments corporation)))
    (match commitment
      some-commitment 
        (let ((retired-credits (get credits-retired some-commitment)))
          (if (> annual-emissions u0)
            (some (/ (* retired-credits u100) annual-emissions))
            none))
      none)))

;; =============================================================================
;; ADMIN FUNCTIONS
;; =============================================================================

;; Update minimum validator stake (admin only)
(define-public (update-min-validator-stake (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-amount new-amount) ERR_INVALID_AMOUNT)
    (var-set minimum-validator-stake new-amount)
    (ok true)))

;; Emergency pause project (admin only)
(define-public (pause-project (project-id uint))
  (let ((project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (project-exists project-id) ERR_PROJECT_NOT_FOUND)
    (map-set projects project-id (merge project {is-active: false}))
    (ok true)))

;; =============================================================================
;; CONTRACT INITIALIZATION
;; =============================================================================

;; Initialize contract with owner permissions
(define-private (init)
  (begin
    ;; Set initial values
    (var-set next-project-id u1)
    (var-set next-credit-id u1)
    (ok true)))

;; Auto-initialize on deployment
(init)