;; MuseNet - Tokenized Museum Ticketing System
;; A comprehensive smart contract for managing museum tickets as digital assets
;; Provides secure ticket minting, validation, transfers, and exhibition management

;; =============================================================================
;; CONSTANTS
;; =============================================================================

;; Error codes
(define-constant ERR-TICKET-NOT-FOUND (err u100))
(define-constant ERR-EXHIBITION-NOT-FOUND (err u101))
(define-constant ERR-NOT-TICKET-OWNER (err u102))
(define-constant ERR-TICKET-ALREADY-USED (err u103))
(define-constant ERR-EXHIBITION-AT-CAPACITY (err u104))
(define-constant ERR-EXHIBITION-NOT-ACTIVE (err u105))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u106))
(define-constant ERR-NOT-AUTHORIZED-MUSEUM (err u107))
(define-constant ERR-INVALID-EXHIBITION-PARAMS (err u108))
(define-constant ERR-EXHIBITION-ALREADY-EXISTS (err u109))
(define-constant ERR-TICKET-TRANSFER-FAILED (err u110))
(define-constant ERR-EXHIBITION-ENDED (err u111))
(define-constant ERR-EXHIBITION-NOT-STARTED (err u112))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-TICKET-PRICE u100000) ;; 0.1 STX minimum
(define-constant MAX-EXHIBITION-CAPACITY u10000)
(define-constant BLOCKS-PER-DAY u144) ;; Approximately 144 blocks per day

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

;; Global counters for unique IDs
(define-data-var next-ticket-id uint u1)
(define-data-var next-exhibition-id uint u1)
(define-data-var total-tickets-minted uint u0)
(define-data-var total-revenue uint u0)

;; =============================================================================
;; DATA MAPS
;; =============================================================================

;; Ticket data structure
(define-map tickets
  uint ;; ticket-id
  {
    owner: principal,
    exhibition-id: uint,
    mint-block: uint,
    price-paid: uint,
    used: bool,
    transfer-count: uint
  }
)

;; Exhibition data structure  
(define-map exhibitions
  uint ;; exhibition-id
  {
    name: (string-ascii 64),
    museum: principal,
    max-capacity: uint,
    current-sales: uint,
    price: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    revenue-generated: uint
  }
)

;; Museum authorization registry
(define-map authorized-museums principal bool)

;; Track tickets owned by each principal
(define-map user-tickets
  principal
  (list 100 uint) ;; List of ticket IDs owned by user
)

;; Track tickets for each exhibition
(define-map exhibition-tickets
  uint ;; exhibition-id
  (list 10000 uint) ;; List of ticket IDs for exhibition
)

;; Museum statistics
(define-map museum-stats
  principal ;; museum principal
  {
    exhibitions-created: uint,
    total-tickets-sold: uint,
    total-revenue: uint
  }
)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Add ticket to user's list
(define-private (add-ticket-to-user (user principal) (ticket-id uint))
  (let ((current-tickets (default-to (list) (map-get? user-tickets user))))
    (map-set user-tickets user (unwrap-panic (as-max-len? (append current-tickets ticket-id) u100)))
  )
)

;; Remove ticket from user's list
(define-private (remove-ticket-from-user (user principal) (ticket-id uint))
  (let ((current-tickets (default-to (list) (map-get? user-tickets user))))
    (map-set user-tickets user (filter is-not-ticket-id current-tickets))
  )
)

;; Helper function for filtering tickets
(define-private (is-not-ticket-id (id uint))
  (not (is-eq id (var-get next-ticket-id)))
)

;; Validate exhibition parameters
(define-private (validate-exhibition-params (name (string-ascii 64)) (max-capacity uint) (price uint) (duration-blocks uint))
  (and
    (> (len name) u0)
    (<= max-capacity MAX-EXHIBITION-CAPACITY)
    (>= price MIN-TICKET-PRICE)
    (> duration-blocks u0)
  )
)

;; Update museum statistics
(define-private (update-museum-stats (museum principal) (revenue uint))
  (let (
    (current-stats (default-to {exhibitions-created: u0, total-tickets-sold: u0, total-revenue: u0} 
                                (map-get? museum-stats museum)))
  )
    (map-set museum-stats museum {
      exhibitions-created: (get exhibitions-created current-stats),
      total-tickets-sold: (+ (get total-tickets-sold current-stats) u1),
      total-revenue: (+ (get total-revenue current-stats) revenue)
    })
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS
;; =============================================================================

;; Register a museum as authorized to create exhibitions
(define-public (register-museum (museum principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED-MUSEUM)
    (map-set authorized-museums museum true)
    (map-set museum-stats museum {exhibitions-created: u0, total-tickets-sold: u0, total-revenue: u0})
    (ok true)
  )
)

;; Create a new exhibition
(define-public (create-exhibition 
  (name (string-ascii 64))
  (max-capacity uint)
  (price uint)
  (duration-blocks uint)
)
  (let (
    (exhibition-id (var-get next-exhibition-id))
    (museum tx-sender)
    (start-block stacks-block-height)
    (end-block (+ stacks-block-height duration-blocks))
  )
    ;; Validate inputs
    (asserts! (default-to false (map-get? authorized-museums museum)) ERR-NOT-AUTHORIZED-MUSEUM)
    (asserts! (validate-exhibition-params name max-capacity price duration-blocks) ERR-INVALID-EXHIBITION-PARAMS)
    
    ;; Create exhibition
    (map-set exhibitions exhibition-id {
      name: name,
      museum: museum,
      max-capacity: max-capacity,
      current-sales: u0,
      price: price,
      start-block: start-block,
      end-block: end-block,
      active: true,
      revenue-generated: u0
    })
    
    ;; Update counters
    (var-set next-exhibition-id (+ exhibition-id u1))
    
    ;; Update museum stats
    (let (
      (current-stats (default-to {exhibitions-created: u0, total-tickets-sold: u0, total-revenue: u0}
                                  (map-get? museum-stats museum)))
    )
      (map-set museum-stats museum {
        exhibitions-created: (+ (get exhibitions-created current-stats) u1),
        total-tickets-sold: (get total-tickets-sold current-stats),
        total-revenue: (get total-revenue current-stats)
      })
    )
    
    (ok exhibition-id)
  )
)

;; Mint a new ticket for an exhibition
(define-public (mint-ticket (exhibition-id uint))
  (let (
    (ticket-id (var-get next-ticket-id))
    (exhibition (unwrap! (map-get? exhibitions exhibition-id) ERR-EXHIBITION-NOT-FOUND))
    (buyer tx-sender)
  )
    ;; Validate exhibition and capacity
    (asserts! (get active exhibition) ERR-EXHIBITION-NOT-ACTIVE)
    (asserts! (>= stacks-block-height (get start-block exhibition)) ERR-EXHIBITION-NOT-STARTED)
    (asserts! (<= stacks-block-height (get end-block exhibition)) ERR-EXHIBITION-ENDED)
    (asserts! (< (get current-sales exhibition) (get max-capacity exhibition)) ERR-EXHIBITION-AT-CAPACITY)
    
    ;; Process payment
    (try! (stx-transfer? (get price exhibition) buyer (get museum exhibition)))
    
    ;; Create ticket
    (map-set tickets ticket-id {
      owner: buyer,
      exhibition-id: exhibition-id,
      mint-block: stacks-block-height,
      price-paid: (get price exhibition),
      used: false,
      transfer-count: u0
    })
    
    ;; Update exhibition sales
    (map-set exhibitions exhibition-id (merge exhibition {
      current-sales: (+ (get current-sales exhibition) u1),
      revenue-generated: (+ (get revenue-generated exhibition) (get price exhibition))
    }))
    
    ;; Add ticket to user's list
    (add-ticket-to-user buyer ticket-id)
    
    ;; Update global counters
    (var-set next-ticket-id (+ ticket-id u1))
    (var-set total-tickets-minted (+ (var-get total-tickets-minted) u1))
    (var-set total-revenue (+ (var-get total-revenue) (get price exhibition)))
    
    ;; Update museum statistics
    (update-museum-stats (get museum exhibition) (get price exhibition))
    
    (ok ticket-id)
  )
)

;; Transfer ticket ownership
(define-public (transfer-ticket (ticket-id uint) (new-owner principal))
  (let (
    (ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
    (current-owner (get owner ticket))
  )
    ;; Validate ownership and ticket status
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-TICKET-OWNER)
    (asserts! (not (get used ticket)) ERR-TICKET-ALREADY-USED)
    (asserts! (not (is-eq current-owner new-owner)) ERR-TICKET-TRANSFER-FAILED)
    
    ;; Update ticket ownership
    (map-set tickets ticket-id (merge ticket {
      owner: new-owner,
      transfer-count: (+ (get transfer-count ticket) u1)
    }))
    
    ;; Update user ticket lists
    (remove-ticket-from-user current-owner ticket-id)
    (add-ticket-to-user new-owner ticket-id)
    
    (ok true)
  )
)

;; Use/redeem a ticket at museum entry
(define-public (use-ticket (ticket-id uint))
  (let (
    (ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
    (exhibition (unwrap! (map-get? exhibitions (get exhibition-id ticket)) ERR-EXHIBITION-NOT-FOUND))
  )
    ;; Validate ticket and authorization
    (asserts! (or (is-eq tx-sender (get owner ticket)) 
                  (is-eq tx-sender (get museum exhibition))) ERR-NOT-TICKET-OWNER)
    (asserts! (not (get used ticket)) ERR-TICKET-ALREADY-USED)
    (asserts! (get active exhibition) ERR-EXHIBITION-NOT-ACTIVE)
    
    ;; Mark ticket as used
    (map-set tickets ticket-id (merge ticket {used: true}))
    
    (ok true)
  )
)

;; Deactivate an exhibition (museum only)
(define-public (deactivate-exhibition (exhibition-id uint))
  (let (
    (exhibition (unwrap! (map-get? exhibitions exhibition-id) ERR-EXHIBITION-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get museum exhibition)) ERR-NOT-AUTHORIZED-MUSEUM)
    
    (map-set exhibitions exhibition-id (merge exhibition {active: false}))
    (ok true)
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get ticket information
(define-read-only (get-ticket (ticket-id uint))
  (map-get? tickets ticket-id)
)

;; Get exhibition information
(define-read-only (get-exhibition (exhibition-id uint))
  (map-get? exhibitions exhibition-id)
)

;; Get tickets owned by a user
(define-read-only (get-tickets-by-owner (owner principal))
  (default-to (list) (map-get? user-tickets owner))
)

;; Check if a ticket is valid (not used and exhibition is active)
(define-read-only (is-ticket-valid (ticket-id uint))
  (match (map-get? tickets ticket-id)
    ticket (match (map-get? exhibitions (get exhibition-id ticket))
      exhibition (and 
        (not (get used ticket))
        (get active exhibition)
        (>= stacks-block-height (get start-block exhibition))
        (<= stacks-block-height (get end-block exhibition))
      )
      false
    )
    false
  )
)

;; Get exhibition sales information
(define-read-only (get-exhibition-sales (exhibition-id uint))
  (match (map-get? exhibitions exhibition-id)
    exhibition (ok {
      current-sales: (get current-sales exhibition),
      max-capacity: (get max-capacity exhibition),
      available-tickets: (- (get max-capacity exhibition) (get current-sales exhibition)),
      revenue-generated: (get revenue-generated exhibition)
    })
    ERR-EXHIBITION-NOT-FOUND
  )
)

;; Check if museum is authorized
(define-read-only (is-authorized-museum (museum principal))
  (default-to false (map-get? authorized-museums museum))
)

;; Get museum statistics
(define-read-only (get-museum-stats (museum principal))
  (map-get? museum-stats museum)
)

;; Get global contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-tickets-minted: (var-get total-tickets-minted),
    total-revenue: (var-get total-revenue),
    next-ticket-id: (var-get next-ticket-id),
    next-exhibition-id: (var-get next-exhibition-id)
  })
)

;; Get ticket price for an exhibition
(define-read-only (get-ticket-price (exhibition-id uint))
  (match (map-get? exhibitions exhibition-id)
    exhibition (ok (get price exhibition))
    ERR-EXHIBITION-NOT-FOUND
  )
)

;; Check if exhibition is currently accepting tickets
(define-read-only (is-exhibition-accepting-tickets (exhibition-id uint))
  (match (map-get? exhibitions exhibition-id)
    exhibition (ok (and
      (get active exhibition)
      (>= stacks-block-height (get start-block exhibition))
      (<= stacks-block-height (get end-block exhibition))
      (< (get current-sales exhibition) (get max-capacity exhibition))
    ))
    ERR-EXHIBITION-NOT-FOUND
  )
)

