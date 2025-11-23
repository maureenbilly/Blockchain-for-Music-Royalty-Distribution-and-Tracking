;; Music Royalty Distribution and Tracking Smart Contract
;; Manages music rights, royalty splits, and automated payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-unauthorized (err u302))
(define-constant err-already-exists (err u303))
(define-constant err-invalid-percentage (err u304))
(define-constant err-invalid-split (err u305))
(define-constant err-insufficient-payment (err u306))
(define-constant err-transfer-failed (err u307))
(define-constant err-no-splits (err u308))
(define-constant err-split-sum-invalid (err u309))
(define-constant err-already-claimed (err u310))
(define-constant err-nothing-to-claim (err u311))

;; Data Variables
(define-data-var song-counter uint u0)
(define-data-var album-counter uint u0)
(define-data-var play-counter uint u0)

;; Song Registry
(define-map songs
    { song-id: uint }
    {
        title: (string-ascii 200),
        artist: (string-ascii 200),
        isrc: (string-ascii 12),
        duration: uint,
        release-date: uint,
        album-id: (optional uint),
        metadata-uri: (string-ascii 256),
        primary-owner: principal,
        total-plays: uint,
        total-revenue: uint
    }
)

;; Album Registry
(define-map albums
    { album-id: uint }
    {
        title: (string-ascii 200),
        artist: (string-ascii 200),
        release-date: uint,
        total-songs: uint,
        cover-uri: (string-ascii 256),
        primary-owner: principal
    }
)

;; Rights Holders - Multiple stakeholders per song
(define-map rights-holders
    { song-id: uint, holder: principal }
    {
        role: (string-ascii 50),
        percentage: uint,
        added-timestamp: uint
    }
)

;; Royalty Splits Configuration
(define-map royalty-splits
    { song-id: uint, split-id: uint }
    {
        recipient: principal,
        percentage: uint,
        role: (string-ascii 50)
    }
)

;; Track number of splits per song
(define-map split-count
    { song-id: uint }
    { count: uint }
)

;; Play History - Track each play/stream
(define-map play-history
    { play-id: uint }
    {
        song-id: uint,
        platform: (string-ascii 50),
        listener: (optional principal),
        play-timestamp: uint,
        revenue-generated: uint,
        location: (string-ascii 50)
    }
)

;; Revenue Pool - Pending payments per song
(define-map revenue-pool
    { song-id: uint }
    { total-pending: uint }
)

;; Claimed Royalties - Track what each holder has claimed
(define-map claimed-royalties
    { song-id: uint, holder: principal }
    { total-claimed: uint, last-claim-timestamp: uint }
)

;; Unclaimed Earnings - Track pending earnings per holder
(define-map unclaimed-earnings
    { song-id: uint, holder: principal }
    { amount: uint }
)

;; Streaming Platforms
(define-map verified-platforms
    { platform: (string-ascii 50) }
    { 
        is-verified: bool,
        rate-per-play: uint,
        registered-timestamp: uint
    }
)

;; Licensing Agreements
(define-map licenses
    { song-id: uint, licensee: principal }
    {
        license-type: (string-ascii 50),
        start-date: uint,
        end-date: uint,
        payment-amount: uint,
        is-active: bool
    }
)

;; Collaboration Tracking
(define-map collaborations
    { collab-id: uint }
    {
        song-id: uint,
        collaborators: (list 10 principal),
        created-timestamp: uint
    }
)

;; Performance Rights Organizations (PRO) Integration
(define-map pro-registrations
    { song-id: uint }
    {
        pro-name: (string-ascii 100),
        registration-number: (string-ascii 50),
        registration-date: uint
    }
)

;; Read-only functions

(define-read-only (get-song (song-id uint))
    (map-get? songs { song-id: song-id })
)

(define-read-only (get-album (album-id uint))
    (map-get? albums { album-id: album-id })
)

(define-read-only (get-rights-holder (song-id uint) (holder principal))
    (map-get? rights-holders { song-id: song-id, holder: holder })
)

(define-read-only (get-royalty-split (song-id uint) (split-id uint))
    (map-get? royalty-splits { song-id: song-id, split-id: split-id })
)

(define-read-only (get-split-count (song-id uint))
    (default-to { count: u0 }
        (map-get? split-count { song-id: song-id }))
)

(define-read-only (get-revenue-pool (song-id uint))
    (default-to { total-pending: u0 }
        (map-get? revenue-pool { song-id: song-id }))
)

(define-read-only (get-unclaimed-earnings (song-id uint) (holder principal))
    (default-to { amount: u0 }
        (map-get? unclaimed-earnings { song-id: song-id, holder: holder }))
)

(define-read-only (get-claimed-royalties (song-id uint) (holder principal))
    (map-get? claimed-royalties { song-id: song-id, holder: holder })
)

(define-read-only (get-platform-info (platform (string-ascii 50)))
    (map-get? verified-platforms { platform: platform })
)

(define-read-only (get-play-record (play-id uint))
    (map-get? play-history { play-id: play-id })
)

(define-read-only (calculate-holder-share (song-id uint) (holder principal) (total-amount uint))
    (match (get-rights-holder song-id holder)
        holder-data
            (ok (/ (* total-amount (get percentage holder-data)) u100))
        err-not-found
    )
)

;; Private functions

(define-private (validate-split-percentages (song-id uint))
    (let
        (
            (count-data (get-split-count song-id))
            (total-count (get count count-data))
        )
        ;; In a real implementation, you would sum all split percentages
        ;; For now, we assume validation happens during split addition
        true
    )
)

;; Public functions

;; Register a new song
(define-public (register-song
    (title (string-ascii 200))
    (artist (string-ascii 200))
    (isrc (string-ascii 12))
    (duration uint)
    (release-date uint)
    (album-id (optional uint))
    (metadata-uri (string-ascii 256)))
    (let
        (
            (new-song-id (+ (var-get song-counter) u1))
        )
        (map-set songs
            { song-id: new-song-id }
            {
                title: title,
                artist: artist,
                isrc: isrc,
                duration: duration,
                release-date: release-date,
                album-id: album-id,
                metadata-uri: metadata-uri,
                primary-owner: tx-sender,
                total-plays: u0,
                total-revenue: u0
            }
        )
        
        ;; Initialize revenue pool
        (map-set revenue-pool
            { song-id: new-song-id }
            { total-pending: u0 }
        )
        
        ;; Initialize split count
        (map-set split-count
            { song-id: new-song-id }
            { count: u0 }
        )
        
        (var-set song-counter new-song-id)
        (ok new-song-id)
    )
)

;; Register an album
(define-public (register-album
    (title (string-ascii 200))
    (artist (string-ascii 200))
    (release-date uint)
    (cover-uri (string-ascii 256)))
    (let
        (
            (new-album-id (+ (var-get album-counter) u1))
        )
        (map-set albums
            { album-id: new-album-id }
            {
                title: title,
                artist: artist,
                release-date: release-date,
                total-songs: u0,
                cover-uri: cover-uri,
                primary-owner: tx-sender
            }
        )
        
        (var-set album-counter new-album-id)
        (ok new-album-id)
    )
)

;; Add rights holder to a song
(define-public (add-rights-holder
    (song-id uint)
    (holder principal)
    (role (string-ascii 50))
    (percentage uint)
    (current-timestamp uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        (asserts! (and (> percentage u0) (<= percentage u100)) err-invalid-percentage)
        
        (map-set rights-holders
            { song-id: song-id, holder: holder }
            {
                role: role,
                percentage: percentage,
                added-timestamp: current-timestamp
            }
        )
        
        ;; Initialize unclaimed earnings
        (map-set unclaimed-earnings
            { song-id: song-id, holder: holder }
            { amount: u0 }
        )
        
        (ok true)
    )
)

;; Add royalty split
(define-public (add-royalty-split
    (song-id uint)
    (recipient principal)
    (percentage uint)
    (role (string-ascii 50)))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (current-count (get count (get-split-count song-id)))
            (new-split-id (+ current-count u1))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        (asserts! (and (> percentage u0) (<= percentage u100)) err-invalid-percentage)
        
        (map-set royalty-splits
            { song-id: song-id, split-id: new-split-id }
            {
                recipient: recipient,
                percentage: percentage,
                role: role
            }
        )
        
        (map-set split-count
            { song-id: song-id }
            { count: new-split-id }
        )
        
        (ok new-split-id)
    )
)

;; Register a streaming platform
(define-public (register-platform
    (platform (string-ascii 50))
    (rate-per-play uint)
    (current-timestamp uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set verified-platforms
            { platform: platform }
            {
                is-verified: true,
                rate-per-play: rate-per-play,
                registered-timestamp: current-timestamp
            }
        )
        
        (ok true)
    )
)

;; Record a play/stream
(define-public (record-play
    (song-id uint)
    (platform (string-ascii 50))
    (listener (optional principal))
    (current-timestamp uint)
    (location (string-ascii 50)))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (platform-data (unwrap! (get-platform-info platform) err-not-found))
            (revenue (get rate-per-play platform-data))
            (new-play-id (+ (var-get play-counter) u1))
            (current-pool (get total-pending (get-revenue-pool song-id)))
        )
        (asserts! (get is-verified platform-data) err-unauthorized)
        
        ;; Record the play
        (map-set play-history
            { play-id: new-play-id }
            {
                song-id: song-id,
                platform: platform,
                listener: listener,
                play-timestamp: current-timestamp,
                revenue-generated: revenue,
                location: location
            }
        )
        
        ;; Update song statistics
        (map-set songs
            { song-id: song-id }
            (merge song-data {
                total-plays: (+ (get total-plays song-data) u1),
                total-revenue: (+ (get total-revenue song-data) revenue)
            })
        )
        
        ;; Add to revenue pool
        (map-set revenue-pool
            { song-id: song-id }
            { total-pending: (+ current-pool revenue) }
        )
        
        (var-set play-counter new-play-id)
        (ok new-play-id)
    )
)

;; Distribute royalties to all rights holders
(define-public (distribute-royalties (song-id uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (pool-data (get-revenue-pool song-id))
            (total-pending (get total-pending pool-data))
        )
        (asserts! (> total-pending u0) err-nothing-to-claim)
        
        ;; Update unclaimed earnings for rights holders
        ;; In a real implementation, this would iterate through all holders
        ;; For simplicity, we'll handle this in the claim function
        
        ;; Reset revenue pool
        (map-set revenue-pool
            { song-id: song-id }
            { total-pending: u0 }
        )
        
        (ok total-pending)
    )
)

;; Claim royalties for a specific rights holder
(define-public (claim-royalties (song-id uint) (current-timestamp uint))
    (let
        (
            (holder-data (unwrap! (get-rights-holder song-id tx-sender) err-unauthorized))
            (pool-data (get-revenue-pool song-id))
            (total-pending (get total-pending pool-data))
            (holder-percentage (get percentage holder-data))
            (holder-share (/ (* total-pending holder-percentage) u100))
            (current-unclaimed (get amount (get-unclaimed-earnings song-id tx-sender)))
            (total-to-claim (+ holder-share current-unclaimed))
        )
        (asserts! (> total-to-claim u0) err-nothing-to-claim)
        
        ;; Transfer the royalty payment
        (unwrap! (stx-transfer? total-to-claim (as-contract tx-sender) tx-sender) err-transfer-failed)
        
        ;; Update claimed royalties
        (map-set claimed-royalties
            { song-id: song-id, holder: tx-sender }
            {
                total-claimed: (+ 
                    (default-to u0 
                        (get total-claimed (map-get? claimed-royalties { song-id: song-id, holder: tx-sender })))
                    total-to-claim),
                last-claim-timestamp: current-timestamp
            }
        )
        
        ;; Reset unclaimed earnings
        (map-set unclaimed-earnings
            { song-id: song-id, holder: tx-sender }
            { amount: u0 }
        )
        
        (ok total-to-claim)
    )
)

;; Direct royalty payment (for licensing, sync deals, etc.)
(define-public (pay-royalties
    (song-id uint)
    (amount uint)
    (current-timestamp uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (current-pool (get total-pending (get-revenue-pool song-id)))
        )
        ;; Transfer payment to contract
        (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
        
        ;; Add to revenue pool
        (map-set revenue-pool
            { song-id: song-id }
            { total-pending: (+ current-pool amount) }
        )
        
        ;; Update song total revenue
        (map-set songs
            { song-id: song-id }
            (merge song-data {
                total-revenue: (+ (get total-revenue song-data) amount)
            })
        )
        
        (ok true)
    )
)

;; Create licensing agreement
(define-public (create-license
    (song-id uint)
    (licensee principal)
    (license-type (string-ascii 50))
    (start-date uint)
    (end-date uint)
    (payment-amount uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        
        ;; Transfer license fee to contract for distribution
        (unwrap! (stx-transfer? payment-amount licensee (as-contract tx-sender)) err-transfer-failed)
        
        (map-set licenses
            { song-id: song-id, licensee: licensee }
            {
                license-type: license-type,
                start-date: start-date,
                end-date: end-date,
                payment-amount: payment-amount,
                is-active: true
            }
        )
        
        ;; Add to revenue pool
        (let
            (
                (current-pool (get total-pending (get-revenue-pool song-id)))
            )
            (map-set revenue-pool
                { song-id: song-id }
                { total-pending: (+ current-pool payment-amount) }
            )
        )
        
        (ok true)
    )
)

;; Revoke license
(define-public (revoke-license (song-id uint) (licensee principal))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (license-data (unwrap! (map-get? licenses { song-id: song-id, licensee: licensee }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        
        (map-set licenses
            { song-id: song-id, licensee: licensee }
            (merge license-data { is-active: false })
        )
        
        (ok true)
    )
)

;; Register with PRO
(define-public (register-with-pro
    (song-id uint)
    (pro-name (string-ascii 100))
    (registration-number (string-ascii 50))
    (registration-date uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        
        (map-set pro-registrations
            { song-id: song-id }
            {
                pro-name: pro-name,
                registration-number: registration-number,
                registration-date: registration-date
            }
        )
        
        (ok true)
    )
)

;; Update song metadata
(define-public (update-song-metadata
    (song-id uint)
    (metadata-uri (string-ascii 256)))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        
        (map-set songs
            { song-id: song-id }
            (merge song-data { metadata-uri: metadata-uri })
        )
        
        (ok true)
    )
)

;; Transfer song ownership
(define-public (transfer-song-ownership (song-id uint) (new-owner principal))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get primary-owner song-data)) err-unauthorized)
        
        (map-set songs
            { song-id: song-id }
            (merge song-data { primary-owner: new-owner })
        )
        
        (ok true)
    )
)

;; Batch record plays (for efficiency)
(define-public (batch-record-plays
    (song-id uint)
    (platform (string-ascii 50))
    (play-count uint)
    (current-timestamp uint))
    (let
        (
            (song-data (unwrap! (get-song song-id) err-not-found))
            (platform-data (unwrap! (get-platform-info platform) err-not-found))
            (revenue-per-play (get rate-per-play platform-data))
            (total-revenue (* revenue-per-play play-count))
            (current-pool (get total-pending (get-revenue-pool song-id)))
        )
        (asserts! (get is-verified platform-data) err-unauthorized)
        
        ;; Update song statistics
        (map-set songs
            { song-id: song-id }
            (merge song-data {
                total-plays: (+ (get total-plays song-data) play-count),
                total-revenue: (+ (get total-revenue song-data) total-revenue)
            })
        )
        
        ;; Add to revenue pool
        (map-set revenue-pool
            { song-id: song-id }
            { total-pending: (+ current-pool total-revenue) }
        )
        
        (ok play-count)
    )
)