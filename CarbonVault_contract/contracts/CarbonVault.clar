;; title: CarbonVault
;; version: 1.0.0
;; summary: Carbon removal protocol tokenizing direct air capture technology
;; description: A comprehensive smart contract for tokenizing carbon removal credits,
;;              managing direct air capture (DAC) infrastructure, and tracking
;;              atmospheric remediation efforts on the Stacks blockchain.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; Carbon Credit Token - represents verified carbon removal
(define-fungible-token carbon-credit)

;; Carbon Vault NFT - represents ownership in DAC infrastructure
(define-non-fungible-token carbon-vault-nft uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-VAULT-NOT-FOUND (err u103))
(define-constant ERR-VAULT-INACTIVE (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-NOT-VERIFIED (err u106))
(define-constant ERR-INVALID-VAULT-TYPE (err u107))
(define-constant ERR-COOLDOWN-ACTIVE (err u108))
(define-constant ERR-MAX-SUPPLY-REACHED (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-INVALID-RECIPIENT (err u111))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-CARBON-SUPPLY u1000000000000) ;; 1 trillion max carbon credits
(define-constant VERIFICATION-COOLDOWN u144) ;; ~24 hours in blocks
(define-constant MIN-DEPOSIT u1000000) ;; 1 STX minimum deposit

;; Vault types
(define-constant VAULT-TYPE-DAC u1)          ;; Direct Air Capture
(define-constant VAULT-TYPE-INFRASTRUCTURE u2) ;; Remediation Infrastructure
(define-constant VAULT-TYPE-ADVANCEMENT u3)    ;; Decarbonization Advancement

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Global state
(define-data-var total-carbon-removed uint u0)
(define-data-var total-vaults uint u0)
(define-data-var protocol-paused bool false)
(define-data-var carbon-price-per-ton uint u50000000) ;; 50 STX per ton
(define-data-var verification-threshold uint u3) ;; Required verifiers
(define-data-var treasury-balance uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Carbon Vault Registry
(define-map carbon-vaults
    uint
    {
        owner: principal,
        vault-type: uint,
        name: (string-ascii 64),
        location: (string-ascii 128),
        capacity-tons: uint,
        carbon-captured: uint,
        created-at: uint,
        last-verified: uint,
        is-active: bool,
        verification-count: uint
    }
)

;; User carbon credit balances tracking
(define-map user-carbon-stats
    principal
    {
        total-credits-earned: uint,
        total-credits-retired: uint,
        vaults-owned: uint,
        last-activity: uint
    }
)

;; Verifier registry
(define-map verifiers
    principal
    {
        is-active: bool,
        verifications-count: uint,
        reputation-score: uint,
        joined-at: uint
    }
)

;; Vault verification tracking
(define-map vault-verifications
    { vault-id: uint, verifier: principal }
    {
        verified-at: uint,
        carbon-verified: uint
    }
)

;; Retirement records
(define-map retirement-records
    uint
    {
        retiree: principal,
        amount: uint,
        retired-at: uint,
        purpose: (string-ascii 256)
    }
)

(define-data-var retirement-counter uint u0)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is an active verifier
(define-private (is-verifier (account principal))
    (match (map-get? verifiers account)
        verifier (get is-active verifier)
        false
    )
)

;; Check if protocol is active
(define-private (is-protocol-active)
    (not (var-get protocol-paused))
)

;; Calculate carbon credits from captured tons
(define-private (calculate-credits (tons uint))
    (* tons u1000000) ;; 1 million credits per ton
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Create a new carbon vault
(define-public (create-vault
    (vault-type uint)
    (name (string-ascii 64))
    (location (string-ascii 128))
    (capacity-tons uint))
    (let
        (
            (vault-id (+ (var-get total-vaults) u1))
            (caller tx-sender)
        )
        ;; Validations
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (or (is-eq vault-type VAULT-TYPE-DAC)
                      (or (is-eq vault-type VAULT-TYPE-INFRASTRUCTURE)
                          (is-eq vault-type VAULT-TYPE-ADVANCEMENT)))
                  ERR-INVALID-VAULT-TYPE)
        (asserts! (> capacity-tons u0) ERR-INVALID-AMOUNT)

        ;; Create vault entry
        (map-set carbon-vaults vault-id {
            owner: caller,
            vault-type: vault-type,
            name: name,
            location: location,
            capacity-tons: capacity-tons,
            carbon-captured: u0,
            created-at: stacks-block-height,
            last-verified: u0,
            is-active: true,
            verification-count: u0
        })

        ;; Mint NFT for vault ownership
        (try! (nft-mint? carbon-vault-nft vault-id caller))

        ;; Update user stats
        (match (map-get? user-carbon-stats caller)
            existing-stats
            (map-set user-carbon-stats caller
                (merge existing-stats {
                    vaults-owned: (+ (get vaults-owned existing-stats) u1),
                    last-activity: stacks-block-height
                }))
            (map-set user-carbon-stats caller {
                total-credits-earned: u0,
                total-credits-retired: u0,
                vaults-owned: u1,
                last-activity: stacks-block-height
            })
        )

        ;; Update global state
        (var-set total-vaults vault-id)

        (ok vault-id)
    )
)

;; Record carbon capture in a vault
(define-public (record-carbon-capture (vault-id uint) (tons-captured uint))
    (let
        (
            (vault (unwrap! (map-get? carbon-vaults vault-id) ERR-VAULT-NOT-FOUND))
            (caller tx-sender)
            (new-total (+ (get carbon-captured vault) tons-captured))
        )
        ;; Validations
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (is-eq (get owner vault) caller) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active vault) ERR-VAULT-INACTIVE)
        (asserts! (> tons-captured u0) ERR-INVALID-AMOUNT)
        (asserts! (<= new-total (get capacity-tons vault)) ERR-INVALID-AMOUNT)

        ;; Update vault
        (map-set carbon-vaults vault-id
            (merge vault {
                carbon-captured: new-total
            })
        )

        ;; Update global carbon removed
        (var-set total-carbon-removed (+ (var-get total-carbon-removed) tons-captured))

        (ok new-total)
    )
)

;; Verify carbon capture (verifiers only)
(define-public (verify-carbon-capture (vault-id uint) (verified-tons uint))
    (let
        (
            (vault (unwrap! (map-get? carbon-vaults vault-id) ERR-VAULT-NOT-FOUND))
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers caller) ERR-NOT-AUTHORIZED))
            (new-verification-count (+ (get verification-count vault) u1))
        )
        ;; Validations
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (get is-active verifier-data) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active vault) ERR-VAULT-INACTIVE)
        (asserts! (<= verified-tons (get carbon-captured vault)) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? vault-verifications { vault-id: vault-id, verifier: caller }))
                  ERR-ALREADY-VERIFIED)

        ;; Record verification
        (map-set vault-verifications
            { vault-id: vault-id, verifier: caller }
            {
                verified-at: stacks-block-height,
                carbon-verified: verified-tons
            }
        )

        ;; Update vault verification count
        (map-set carbon-vaults vault-id
            (merge vault {
                verification-count: new-verification-count,
                last-verified: stacks-block-height
            })
        )

        ;; Update verifier stats
        (map-set verifiers caller
            (merge verifier-data {
                verifications-count: (+ (get verifications-count verifier-data) u1)
            })
        )

        ;; If threshold met, mint carbon credits to vault owner
        (if (>= new-verification-count (var-get verification-threshold))
            (let
                (
                    (credits-to-mint (calculate-credits verified-tons))
                    (vault-owner (get owner vault))
                )
                (asserts! (<= (+ (ft-get-supply carbon-credit) credits-to-mint) MAX-CARBON-SUPPLY)
                          ERR-MAX-SUPPLY-REACHED)
                (try! (ft-mint? carbon-credit credits-to-mint vault-owner))

                ;; Update user stats
                (match (map-get? user-carbon-stats vault-owner)
                    existing-stats
                    (map-set user-carbon-stats vault-owner
                        (merge existing-stats {
                            total-credits-earned: (+ (get total-credits-earned existing-stats) credits-to-mint),
                            last-activity: stacks-block-height
                        }))
                    (map-set user-carbon-stats vault-owner {
                        total-credits-earned: credits-to-mint,
                        total-credits-retired: u0,
                        vaults-owned: u0,
                        last-activity: stacks-block-height
                    })
                )
                (ok true)
            )
            (ok true)
        )
    )
)

;; Transfer carbon credits
(define-public (transfer-credits (amount uint) (recipient principal))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq caller recipient)) ERR-INVALID-RECIPIENT)

        (try! (ft-transfer? carbon-credit amount caller recipient))

        (ok true)
    )
)

;; Retire carbon credits (permanent removal from circulation)
(define-public (retire-credits (amount uint) (purpose (string-ascii 256)))
    (let
        (
            (caller tx-sender)
            (retirement-id (+ (var-get retirement-counter) u1))
        )
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance carbon-credit caller) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Burn the credits
        (try! (ft-burn? carbon-credit amount caller))

        ;; Record retirement
        (map-set retirement-records retirement-id {
            retiree: caller,
            amount: amount,
            retired-at: stacks-block-height,
            purpose: purpose
        })

        ;; Update user stats
        (match (map-get? user-carbon-stats caller)
            existing-stats
            (map-set user-carbon-stats caller
                (merge existing-stats {
                    total-credits-retired: (+ (get total-credits-retired existing-stats) amount),
                    last-activity: stacks-block-height
                }))
            (map-set user-carbon-stats caller {
                total-credits-earned: u0,
                total-credits-retired: amount,
                vaults-owned: u0,
                last-activity: stacks-block-height
            })
        )

        ;; Update counter
        (var-set retirement-counter retirement-id)

        (ok retirement-id)
    )
)

;; Purchase carbon credits with STX
(define-public (purchase-credits (stx-amount uint))
    (let
        (
            (caller tx-sender)
            (price-per-ton (var-get carbon-price-per-ton))
            (credits-to-receive (/ (* stx-amount u1000000) price-per-ton))
        )
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (>= stx-amount MIN-DEPOSIT) ERR-INVALID-AMOUNT)
        (asserts! (> credits-to-receive u0) ERR-INVALID-AMOUNT)
        (asserts! (<= (+ (ft-get-supply carbon-credit) credits-to-receive) MAX-CARBON-SUPPLY)
                  ERR-MAX-SUPPLY-REACHED)

        ;; Transfer STX to contract
        (try! (stx-transfer? stx-amount caller (as-contract tx-sender)))

        ;; Update treasury
        (var-set treasury-balance (+ (var-get treasury-balance) stx-amount))

        ;; Mint carbon credits
        (try! (ft-mint? carbon-credit credits-to-receive caller))

        ;; Update user stats
        (match (map-get? user-carbon-stats caller)
            existing-stats
            (map-set user-carbon-stats caller
                (merge existing-stats {
                    total-credits-earned: (+ (get total-credits-earned existing-stats) credits-to-receive),
                    last-activity: stacks-block-height
                }))
            (map-set user-carbon-stats caller {
                total-credits-earned: credits-to-receive,
                total-credits-retired: u0,
                vaults-owned: u0,
                last-activity: stacks-block-height
            })
        )

        (ok credits-to-receive)
    )
)

;; Transfer vault ownership (NFT transfer)
(define-public (transfer-vault (vault-id uint) (new-owner principal))
    (let
        (
            (vault (unwrap! (map-get? carbon-vaults vault-id) ERR-VAULT-NOT-FOUND))
            (caller tx-sender)
        )
        (asserts! (is-protocol-active) ERR-VAULT-INACTIVE)
        (asserts! (is-eq (get owner vault) caller) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq caller new-owner)) ERR-INVALID-RECIPIENT)

        ;; Transfer NFT
        (try! (nft-transfer? carbon-vault-nft vault-id caller new-owner))

        ;; Update vault ownership
        (map-set carbon-vaults vault-id
            (merge vault {
                owner: new-owner
            })
        )

        ;; Update old owner stats
        (match (map-get? user-carbon-stats caller)
            old-stats
            (map-set user-carbon-stats caller
                (merge old-stats {
                    vaults-owned: (- (get vaults-owned old-stats) u1),
                    last-activity: stacks-block-height
                }))
            true
        )

        ;; Update new owner stats
        (match (map-get? user-carbon-stats new-owner)
            new-stats
            (map-set user-carbon-stats new-owner
                (merge new-stats {
                    vaults-owned: (+ (get vaults-owned new-stats) u1),
                    last-activity: stacks-block-height
                }))
            (map-set user-carbon-stats new-owner {
                total-credits-earned: u0,
                total-credits-retired: u0,
                vaults-owned: u1,
                last-activity: stacks-block-height
            })
        )

        (ok true)
    )
)

;; ============================================
;; ADMIN FUNCTIONS
;; ============================================

;; Add a new verifier (owner only)
(define-public (add-verifier (verifier-address principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set verifiers verifier-address {
            is-active: true,
            verifications-count: u0,
            reputation-score: u100,
            joined-at: stacks-block-height
        })

        (ok true)
    )
)

;; Remove a verifier (owner only)
(define-public (remove-verifier (verifier-address principal))
    (let
        (
            (verifier-data (unwrap! (map-get? verifiers verifier-address) ERR-NOT-VERIFIED))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set verifiers verifier-address
            (merge verifier-data {
                is-active: false
            })
        )

        (ok true)
    )
)

;; Update carbon price (owner only)
(define-public (set-carbon-price (new-price uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-price u0) ERR-INVALID-AMOUNT)

        (var-set carbon-price-per-ton new-price)
        (ok true)
    )
)

;; Update verification threshold (owner only)
(define-public (set-verification-threshold (new-threshold uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-threshold u0) ERR-INVALID-AMOUNT)

        (var-set verification-threshold new-threshold)
        (ok true)
    )
)

;; Pause/unpause protocol (owner only)
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Deactivate a vault (owner only)
(define-public (deactivate-vault (vault-id uint))
    (let
        (
            (vault (unwrap! (map-get? carbon-vaults vault-id) ERR-VAULT-NOT-FOUND))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set carbon-vaults vault-id
            (merge vault {
                is-active: false
            })
        )

        (ok true)
    )
)

;; Withdraw treasury funds (owner only)
(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get treasury-balance)) ERR-INSUFFICIENT-BALANCE)

        (try! (as-contract (stx-transfer? amount tx-sender recipient)))

        (var-set treasury-balance (- (var-get treasury-balance) amount))

        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get vault details
(define-read-only (get-vault (vault-id uint))
    (map-get? carbon-vaults vault-id)
)

;; Get user carbon stats
(define-read-only (get-user-stats (user principal))
    (map-get? user-carbon-stats user)
)

;; Get verifier info
(define-read-only (get-verifier (verifier-address principal))
    (map-get? verifiers verifier-address)
)

;; Get carbon credit balance
(define-read-only (get-credit-balance (account principal))
    (ft-get-balance carbon-credit account)
)

;; Get total carbon credits supply
(define-read-only (get-total-supply)
    (ft-get-supply carbon-credit)
)

;; Get total carbon removed globally
(define-read-only (get-total-carbon-removed)
    (var-get total-carbon-removed)
)

;; Get total vaults count
(define-read-only (get-total-vaults)
    (var-get total-vaults)
)

;; Get current carbon price
(define-read-only (get-carbon-price)
    (var-get carbon-price-per-ton)
)

;; Get verification threshold
(define-read-only (get-verification-threshold)
    (var-get verification-threshold)
)

;; Get protocol status
(define-read-only (is-paused)
    (var-get protocol-paused)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get retirement record
(define-read-only (get-retirement-record (retirement-id uint))
    (map-get? retirement-records retirement-id)
)

;; Get total retirements count
(define-read-only (get-total-retirements)
    (var-get retirement-counter)
)

;; Check if vault is verified
(define-read-only (is-vault-verified (vault-id uint))
    (match (map-get? carbon-vaults vault-id)
        vault (>= (get verification-count vault) (var-get verification-threshold))
        false
    )
)

;; Get vault owner
(define-read-only (get-vault-owner (vault-id uint))
    (match (map-get? carbon-vaults vault-id)
        vault (some (get owner vault))
        none
    )
)

;; Check NFT ownership
(define-read-only (get-vault-nft-owner (vault-id uint))
    (nft-get-owner? carbon-vault-nft vault-id)
)

;; Calculate credits for given STX amount
(define-read-only (calculate-credits-for-stx (stx-amount uint))
    (/ (* stx-amount u1000000) (var-get carbon-price-per-ton))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)
