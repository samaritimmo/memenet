;; MemeNet Marketplace - Decentralized Meme Trading Platform
;; A comprehensive marketplace for minting, trading, and managing digital memes as NFTs
;; Built with Clarity smart contracts on Stacks blockchain

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes for contract operations
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MEME-NOT-FOUND (err u101))
(define-constant ERR-LISTING-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-PRICE (err u104))
(define-constant ERR-MEME-NOT-FOR-SALE (err u105))
(define-constant ERR-CANNOT-BUY-OWN-MEME (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))
(define-constant ERR-MEME-ALREADY-LISTED (err u109))
(define-constant ERR-ROYALTY-TOO-HIGH (err u110))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-ROYALTY-PERCENTAGE u1000) ;; 10.00% max royalty
(define-constant PLATFORM-FEE-PERCENTAGE u250) ;; 2.50% platform fee
(define-constant ROYALTY-DENOMINATOR u10000) ;; For percentage calculations

;; ===========================================
;; DATA STORAGE
;; ===========================================

;; Global counters and state
(define-data-var next-meme-id uint u1)
(define-data-var total-memes-minted uint u0)
(define-data-var total-volume-traded uint u0)
(define-data-var platform-earnings uint u0)

;; Meme data structure - stores core meme information
(define-map memes uint {
  id: uint,
  title: (string-ascii 100),
  image-url: (string-ascii 500),
  description: (string-ascii 1000),
  creator: principal,
  owner: principal,
  royalty-percentage: uint,
  created-at: uint,
  mint-price: uint
})

;; Active marketplace listings
(define-map listings uint {
  meme-id: uint,
  seller: principal,
  price: uint,
  listed-at: uint
})

;; User statistics and profiles
(define-map user-stats principal {
  memes-created: uint,
  memes-owned: uint,
  total-spent: uint,
  total-earned: uint,
  last-activity: uint
})

;; Meme ownership mapping for quick lookups
(define-map meme-owners uint principal)

;; Trading history for transparency
(define-map trade-history { meme-id: uint, trade-index: uint } {
  from: principal,
  to: principal,
  price: uint,
  timestamp: uint
})

;; Track trade count per meme for history indexing
(define-map meme-trade-count uint uint)

;; ===========================================
;; PRIVATE HELPER FUNCTIONS
;; ===========================================

;; Calculate platform fee from sale price
(define-private (calculate-platform-fee (price uint))
  (/ (* price PLATFORM-FEE-PERCENTAGE) ROYALTY-DENOMINATOR)
)

;; Calculate royalty payment for original creator
(define-private (calculate-royalty (price uint) (royalty-percentage uint))
  (/ (* price royalty-percentage) ROYALTY-DENOMINATOR)
)

;; Get seller proceeds after fees and royalties
(define-private (calculate-seller-proceeds (price uint) (royalty-amount uint) (platform-fee uint))
  (- (- price royalty-amount) platform-fee)
)

;; Validate meme parameters for minting
(define-private (validate-meme-params (title (string-ascii 100)) (image-url (string-ascii 500)) (royalty-percentage uint))
  (and
    (> (len title) u0)
    (> (len image-url) u0)
    (<= royalty-percentage MAX-ROYALTY-PERCENTAGE)
  )
)

;; Update user statistics after minting
(define-private (update-user-stats-mint (user principal))
  (let ((current-stats (default-to 
                         { memes-created: u0, memes-owned: u0, total-spent: u0, total-earned: u0, last-activity: u0 }
                         (map-get? user-stats user))))
    (map-set user-stats user {
      memes-created: (+ (get memes-created current-stats) u1),
      memes-owned: (+ (get memes-owned current-stats) u1),
      total-spent: (get total-spent current-stats),
      total-earned: (get total-earned current-stats),
      last-activity: stacks-block-height
    })
  )
)

;; Update buyer statistics after purchase
(define-private (update-buyer-stats (buyer principal) (amount uint))
  (let ((current-stats (default-to 
                         { memes-created: u0, memes-owned: u0, total-spent: u0, total-earned: u0, last-activity: u0 }
                         (map-get? user-stats buyer))))
    (map-set user-stats buyer {
      memes-created: (get memes-created current-stats),
      memes-owned: (+ (get memes-owned current-stats) u1),
      total-spent: (+ (get total-spent current-stats) amount),
      total-earned: (get total-earned current-stats),
      last-activity: stacks-block-height
    })
  )
)

;; Update seller statistics after sale
(define-private (update-seller-stats (seller principal) (amount uint))
  (let ((current-stats (default-to 
                         { memes-created: u0, memes-owned: u0, total-spent: u0, total-earned: u0, last-activity: u0 }
                         (map-get? user-stats seller))))
    (map-set user-stats seller {
      memes-created: (get memes-created current-stats),
      memes-owned: (- (get memes-owned current-stats) u1),
      total-spent: (get total-spent current-stats),
      total-earned: (+ (get total-earned current-stats) amount),
      last-activity: stacks-block-height
    })
  )
)

;; Record trade in history for transparency
(define-private (record-trade (meme-id uint) (from principal) (to principal) (price uint))
  (let ((trade-count (default-to u0 (map-get? meme-trade-count meme-id))))
    (begin
      (map-set trade-history { meme-id: meme-id, trade-index: trade-count } {
        from: from,
        to: to,
        price: price,
        timestamp: stacks-block-height
      })
      (map-set meme-trade-count meme-id (+ trade-count u1))
    )
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - MEME MANAGEMENT
;; ===========================================

;; Mint a new meme NFT with metadata
(define-public (mint-meme (title (string-ascii 100)) (image-url (string-ascii 500)) 
                         (description (string-ascii 1000)) (royalty-percentage uint) (mint-price uint))
  (let ((meme-id (var-get next-meme-id)))
    (asserts! (validate-meme-params title image-url royalty-percentage) ERR-INVALID-PARAMETERS)
    (asserts! (> mint-price u0) ERR-INVALID-PRICE)
    
    ;; Create the meme record
    (map-set memes meme-id {
      id: meme-id,
      title: title,
      image-url: image-url,
      description: description,
      creator: tx-sender,
      owner: tx-sender,
      royalty-percentage: royalty-percentage,
      created-at: stacks-block-height,
      mint-price: mint-price
    })
    
    ;; Set ownership mapping
    (map-set meme-owners meme-id tx-sender)
    
    ;; Update counters and user stats
    (var-set next-meme-id (+ meme-id u1))
    (var-set total-memes-minted (+ (var-get total-memes-minted) u1))
    (update-user-stats-mint tx-sender)
    
    (ok meme-id)
  )
)

;; Transfer meme ownership directly (not through marketplace)
(define-public (transfer-meme (meme-id uint) (recipient principal))
  (let ((meme-data (unwrap! (map-get? memes meme-id) ERR-MEME-NOT-FOUND)))
    (asserts! (is-eq (get owner meme-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Update meme owner
    (map-set memes meme-id (merge meme-data { owner: recipient }))
    (map-set meme-owners meme-id recipient)
    
    ;; Update user statistics
    (update-seller-stats tx-sender u0)
    (update-buyer-stats recipient u0)
    
    ;; Record the transfer
    (record-trade meme-id tx-sender recipient u0)
    
    (ok true)
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - MARKETPLACE OPERATIONS
;; ===========================================

;; List a meme for sale in the marketplace
(define-public (list-meme (meme-id uint) (price uint))
  (let ((meme-data (unwrap! (map-get? memes meme-id) ERR-MEME-NOT-FOUND)))
    (asserts! (is-eq (get owner meme-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> price u0) ERR-INVALID-PRICE)
    (asserts! (is-none (map-get? listings meme-id)) ERR-MEME-ALREADY-LISTED)
    
    ;; Create listing
    (map-set listings meme-id {
      meme-id: meme-id,
      seller: tx-sender,
      price: price,
      listed-at: stacks-block-height
    })
    
    (ok true)
  )
)

;; Purchase a listed meme from the marketplace
(define-public (buy-meme (meme-id uint))
  (let (
    (listing-data (unwrap! (map-get? listings meme-id) ERR-LISTING-NOT-FOUND))
    (meme-data (unwrap! (map-get? memes meme-id) ERR-MEME-NOT-FOUND))
    (seller (get seller listing-data))
    (price (get price listing-data))
    (creator (get creator meme-data))
    (royalty-percentage (get royalty-percentage meme-data))
    (royalty-amount (calculate-royalty price royalty-percentage))
    (platform-fee (calculate-platform-fee price))
    (seller-proceeds (calculate-seller-proceeds price royalty-amount platform-fee))
  )
    (asserts! (not (is-eq tx-sender seller)) ERR-CANNOT-BUY-OWN-MEME)
    
    ;; Transfer STX payments
    (try! (stx-transfer? seller-proceeds tx-sender seller))
    (if (> royalty-amount u0)
      (try! (stx-transfer? royalty-amount tx-sender creator))
      true
    )
    (try! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER))
    
    ;; Update meme ownership
    (map-set memes meme-id (merge meme-data { owner: tx-sender }))
    (map-set meme-owners meme-id tx-sender)
    
    ;; Remove listing
    (map-delete listings meme-id)
    
    ;; Update statistics
    (var-set total-volume-traded (+ (var-get total-volume-traded) price))
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    (update-buyer-stats tx-sender price)
    (update-seller-stats seller seller-proceeds)
    
    ;; Record the trade
    (record-trade meme-id seller tx-sender price)
    
    (ok true)
  )
)

;; Update the price of an existing listing
(define-public (update-listing (meme-id uint) (new-price uint))
  (let ((listing-data (unwrap! (map-get? listings meme-id) ERR-LISTING-NOT-FOUND)))
    (asserts! (is-eq (get seller listing-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    
    ;; Update listing with new price
    (map-set listings meme-id (merge listing-data { 
      price: new-price,
      listed-at: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Cancel a marketplace listing
(define-public (cancel-listing (meme-id uint))
  (let ((listing-data (unwrap! (map-get? listings meme-id) ERR-LISTING-NOT-FOUND)))
    (asserts! (is-eq (get seller listing-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Remove listing
    (map-delete listings meme-id)
    
    (ok true)
  )
)

;; ===========================================
;; READ-ONLY FUNCTIONS - DATA ACCESS
;; ===========================================

;; Get complete meme information
(define-read-only (get-meme-info (meme-id uint))
  (map-get? memes meme-id)
)

;; Get marketplace listing details
(define-read-only (get-listing-info (meme-id uint))
  (map-get? listings meme-id)
)

;; Get meme owner
(define-read-only (get-meme-owner (meme-id uint))
  (map-get? meme-owners meme-id)
)

;; Get user statistics and profile
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get marketplace statistics
(define-read-only (get-marketplace-stats)
  {
    total-memes: (var-get total-memes-minted),
    total-volume: (var-get total-volume-traded),
    platform-earnings: (var-get platform-earnings),
    next-meme-id: (var-get next-meme-id)
  }
)

;; Get trade history for a specific meme
(define-read-only (get-trade-history (meme-id uint) (trade-index uint))
  (map-get? trade-history { meme-id: meme-id, trade-index: trade-index })
)

;; Get total number of trades for a meme
(define-read-only (get-meme-trade-count (meme-id uint))
  (default-to u0 (map-get? meme-trade-count meme-id))
)

;; Check if meme exists
(define-read-only (meme-exists (meme-id uint))
  (is-some (map-get? memes meme-id))
)

;; Check if meme is listed for sale
(define-read-only (is-meme-listed (meme-id uint))
  (is-some (map-get? listings meme-id))
)

;; Get contract information
(define-read-only (get-contract-info)
  {
    owner: CONTRACT-OWNER,
    platform-fee: PLATFORM-FEE-PERCENTAGE,
    max-royalty: MAX-ROYALTY-PERCENTAGE,
    version: "1.0.0"
  }
)

