;; title: MoodAI - DAO Governance Sentiment Analyzer
;; version: 1.0.0
;; summary: A comprehensive system for tracking member sentiment in DAOs
;; description: Smart contract for analyzing member sentiment, voting patterns, and engagement in DAO governance

;; === CONSTANTS ===

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SENTIMENT (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-MEMBER-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PARAMETERS (err u105))
(define-constant ERR-PROPOSAL-EXPIRED (err u106))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u107))

;; Sentiment type constants
(define-constant SENTIMENT-POSITIVE u1)
(define-constant SENTIMENT-NEUTRAL u2)
(define-constant SENTIMENT-NEGATIVE u3)
(define-constant SENTIMENT-EXCITED u4)
(define-constant SENTIMENT-CONCERNED u5)

;; Member status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-INACTIVE u2)
(define-constant STATUS-NEW u3)
(define-constant STATUS-VETERAN u4)

;; Vote type constants
(define-constant VOTE-YES u1)
(define-constant VOTE-NO u2)
(define-constant VOTE-ABSTAIN u3)

;; Engagement scoring constants
(define-constant BASE-ENGAGEMENT-SCORE u100)
(define-constant MAX-ENGAGEMENT-SCORE u1000)
(define-constant MIN-REPUTATION-SCORE u10)
(define-constant MAX-REPUTATION-SCORE u500)

;; === DATA VARIABLES ===

;; Contract owner/admin
(define-data-var contract-owner principal tx-sender)

;; Global counters
(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)
(define-data-var total-proposals uint u0)
(define-data-var total-sentiment-entries uint u0)

;; DAO health metrics
(define-data-var dao-health-score uint u750) ;; Out of 1000
(define-data-var last-health-update uint u0)

;; === DATA MAPS ===

;; Member data structure
(define-map members
  { member: principal }
  {
    status: uint,
    engagement-score: uint,
    reputation-score: uint,
    total-votes: uint,
    total-sentiments: uint,
    join-block: uint,
    last-activity: uint
  }
)

;; Proposal data structure
(define-map proposals
  { proposal-id: uint }
  {
    creator: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    created-at: uint,
    expires-at: uint,
    total-votes: uint,
    yes-votes: uint,
    no-votes: uint,
    abstain-votes: uint,
    sentiment-count: uint,
    avg-sentiment: uint,
    is-active: bool
  }
)

;; Member sentiment on proposals
(define-map member-sentiments
  { member: principal, proposal-id: uint }
  {
    sentiment-type: uint,
    intensity: uint, ;; 1-10 scale
    comment: (string-ascii 512),
    timestamp: uint
  }
)

;; Member votes with sentiment context
(define-map member-votes
  { member: principal, proposal-id: uint }
  {
    vote-type: uint,
    sentiment-type: uint,
    confidence: uint, ;; 1-100 scale
    timestamp: uint,
    has-voted: bool
  }
)

;; Proposal sentiment aggregation
(define-map proposal-sentiment-stats
  { proposal-id: uint }
  {
    positive-count: uint,
    neutral-count: uint,
    negative-count: uint,
    excited-count: uint,
    concerned-count: uint,
    total-intensity: uint,
    avg-intensity: uint
  }
)

;; Member engagement history
(define-map member-activity-log
  { member: principal, activity-id: uint }
  {
    activity-type: (string-ascii 64), ;; "vote", "sentiment", "proposal"
    proposal-id: uint,
    timestamp: uint,
    engagement-points: uint
  }
)

;; === PRIVATE FUNCTIONS ===

;; Calculate engagement score based on activity
(define-private (calculate-engagement-score (member principal))
  (let (
    (member-data (unwrap! (map-get? members { member: member }) u0))
    (base-score (get engagement-score member-data))
    (vote-count (get total-votes member-data))
    (sentiment-count (get total-sentiments member-data))
    (activity-bonus (+ (* vote-count u10) (* sentiment-count u5)))
    (new-score (+ base-score activity-bonus))
  )
    (if (> new-score MAX-ENGAGEMENT-SCORE)
      MAX-ENGAGEMENT-SCORE
      new-score
    )
  )
)

;; Update member status based on activity
(define-private (update-member-status (member principal))
  (let (
    (member-data (unwrap! (map-get? members { member: member }) STATUS-NEW))
    (current-block stacks-block-height)
    (last-activity (get last-activity member-data))
    (blocks-since-activity (- current-block last-activity))
    (total-votes (get total-votes member-data))
  )
    (if (> blocks-since-activity u1440) ;; ~10 days assuming 10min blocks
      STATUS-INACTIVE
      (if (> total-votes u20)
        STATUS-VETERAN
        STATUS-ACTIVE
      )
    )
  )
)

;; Calculate reputation score
(define-private (calculate-reputation (member principal))
  (let (
    (member-data (unwrap! (map-get? members { member: member }) u0))
    (engagement (get engagement-score member-data))
    (votes (get total-votes member-data))
    (sentiments (get total-sentiments member-data))
    (base-rep (/ engagement u2))
    (participation-bonus (+ votes sentiments))
    (reputation (+ base-rep participation-bonus))
  )
    (if (> reputation MAX-REPUTATION-SCORE)
      MAX-REPUTATION-SCORE
      (if (< reputation MIN-REPUTATION-SCORE)
        MIN-REPUTATION-SCORE
        reputation
      )
    )
  )
)

;; Validate sentiment type
(define-private (is-valid-sentiment (sentiment uint))
  (and 
    (>= sentiment SENTIMENT-POSITIVE)
    (<= sentiment SENTIMENT-CONCERNED)
  )
)

;; Update proposal sentiment statistics
(define-private (update-proposal-sentiment-stats (proposal-id uint) (sentiment-type uint))
  (let (
    (current-stats (default-to 
      { positive-count: u0, neutral-count: u0, negative-count: u0, 
        excited-count: u0, concerned-count: u0, total-intensity: u0, avg-intensity: u0 }
      (map-get? proposal-sentiment-stats { proposal-id: proposal-id })
    ))
    (updated-stats 
      (if (is-eq sentiment-type SENTIMENT-POSITIVE)
        (merge current-stats { positive-count: (+ (get positive-count current-stats) u1) })
        (if (is-eq sentiment-type SENTIMENT-NEUTRAL)
          (merge current-stats { neutral-count: (+ (get neutral-count current-stats) u1) })
          (if (is-eq sentiment-type SENTIMENT-NEGATIVE)
            (merge current-stats { negative-count: (+ (get negative-count current-stats) u1) })
            (if (is-eq sentiment-type SENTIMENT-EXCITED)
              (merge current-stats { excited-count: (+ (get excited-count current-stats) u1) })
              (merge current-stats { concerned-count: (+ (get concerned-count current-stats) u1) })
            )
          )
        )
      )
    )
  )
    (map-set proposal-sentiment-stats { proposal-id: proposal-id } updated-stats)
    (ok true)
  )
)

;; === PUBLIC FUNCTIONS ===

;; Register a new member
(define-public (register-member)
  (let (
    (member tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? members { member: member })) ERR-ALREADY-VOTED)
    (map-set members { member: member }
      {
        status: STATUS-NEW,
        engagement-score: BASE-ENGAGEMENT-SCORE,
        reputation-score: MIN-REPUTATION-SCORE,
        total-votes: u0,
        total-sentiments: u0,
        join-block: current-block,
        last-activity: current-block
      }
    )
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 256)) (description (string-ascii 1024)) (duration uint))
  (let (
    (proposal-id (var-get next-proposal-id))
    (creator tx-sender)
    (current-block stacks-block-height)
    (expires-at (+ current-block duration))
  )
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> duration u0) ERR-INVALID-PARAMETERS)
    
    ;; Ensure member is registered
    (if (is-none (map-get? members { member: creator }))
      (unwrap-panic (register-member))
      true
    )
    
    (map-set proposals { proposal-id: proposal-id }
      {
        creator: creator,
        title: title,
        description: description,
        created-at: current-block,
        expires-at: expires-at,
        total-votes: u0,
        yes-votes: u0,
        no-votes: u0,
        abstain-votes: u0,
        sentiment-count: u0,
        avg-sentiment: u0,
        is-active: true
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (var-set total-proposals (+ (var-get total-proposals) u1))
    (ok proposal-id)
  )
)

;; Register sentiment on a proposal
(define-public (register-sentiment (proposal-id uint) (sentiment-type uint) (intensity uint) (comment (string-ascii 512)))
  (let (
    (member tx-sender)
    (current-block stacks-block-height)
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
  )
    (asserts! (is-valid-sentiment sentiment-type) ERR-INVALID-SENTIMENT)
    (asserts! (and (>= intensity u1) (<= intensity u10)) ERR-INVALID-PARAMETERS)
    (asserts! (get is-active proposal) ERR-PROPOSAL-EXPIRED)
    (asserts! (<= current-block (get expires-at proposal)) ERR-PROPOSAL-EXPIRED)
    
    ;; Ensure member is registered
    (if (is-none (map-get? members { member: member }))
      (unwrap-panic (register-member))
      true
    )
    
    ;; Record sentiment
    (map-set member-sentiments { member: member, proposal-id: proposal-id }
      {
        sentiment-type: sentiment-type,
        intensity: intensity,
        comment: comment,
        timestamp: current-block
      }
    )
    
    ;; Update member stats
    (let (
      (member-data (unwrap-panic (map-get? members { member: member })))
      (new-sentiment-count (+ (get total-sentiments member-data) u1))
      (new-engagement (calculate-engagement-score member))
      (new-reputation (calculate-reputation member))
      (new-status (update-member-status member))
    )
      (map-set members { member: member }
        (merge member-data {
          total-sentiments: new-sentiment-count,
          engagement-score: new-engagement,
          reputation-score: new-reputation,
          status: new-status,
          last-activity: current-block
        })
      )
    )
    
    ;; Update proposal sentiment stats
    (unwrap-panic (update-proposal-sentiment-stats proposal-id sentiment-type))
    
    ;; Update proposal stats
    (map-set proposals { proposal-id: proposal-id }
      (merge proposal {
        sentiment-count: (+ (get sentiment-count proposal) u1)
      })
    )
    
    (var-set total-sentiment-entries (+ (var-get total-sentiment-entries) u1))
    (ok true)
  )
)

;; Submit vote with sentiment context
(define-public (vote-with-sentiment (proposal-id uint) (vote-type uint) (sentiment-type uint) (confidence uint))
  (let (
    (member tx-sender)
    (current-block stacks-block-height)
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
  )
    (asserts! (and (>= vote-type VOTE-YES) (<= vote-type VOTE-ABSTAIN)) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-sentiment sentiment-type) ERR-INVALID-SENTIMENT)
    (asserts! (and (>= confidence u1) (<= confidence u100)) ERR-INVALID-PARAMETERS)
    (asserts! (get is-active proposal) ERR-PROPOSAL-EXPIRED)
    (asserts! (<= current-block (get expires-at proposal)) ERR-PROPOSAL-EXPIRED)
    
    ;; Check if already voted
    (let (
      (existing-vote (map-get? member-votes { member: member, proposal-id: proposal-id }))
    )
      (asserts! 
        (or (is-none existing-vote) (not (get has-voted (unwrap-panic existing-vote))))
        ERR-ALREADY-VOTED
      )
    )
    
    ;; Ensure member is registered
    (if (is-none (map-get? members { member: member }))
      (unwrap-panic (register-member))
      true
    )
    
    ;; Record vote
    (map-set member-votes { member: member, proposal-id: proposal-id }
      {
        vote-type: vote-type,
        sentiment-type: sentiment-type,
        confidence: confidence,
        timestamp: current-block,
        has-voted: true
      }
    )
    
    ;; Update proposal vote counts
    (let (
      (vote-count-update 
        (if (is-eq vote-type VOTE-YES)
          { total-votes: (+ (get total-votes proposal) u1), yes-votes: (+ (get yes-votes proposal) u1), no-votes: (get no-votes proposal), abstain-votes: (get abstain-votes proposal) }
          (if (is-eq vote-type VOTE-NO)
            { total-votes: (+ (get total-votes proposal) u1), yes-votes: (get yes-votes proposal), no-votes: (+ (get no-votes proposal) u1), abstain-votes: (get abstain-votes proposal) }
            { total-votes: (+ (get total-votes proposal) u1), yes-votes: (get yes-votes proposal), no-votes: (get no-votes proposal), abstain-votes: (+ (get abstain-votes proposal) u1) }
          )
        )
      )
    )
      (map-set proposals { proposal-id: proposal-id }
        (merge proposal vote-count-update)
      )
    )
    
    ;; Update member stats
    (let (
      (member-data (unwrap-panic (map-get? members { member: member })))
      (new-vote-count (+ (get total-votes member-data) u1))
      (new-engagement (calculate-engagement-score member))
      (new-reputation (calculate-reputation member))
      (new-status (update-member-status member))
    )
      (map-set members { member: member }
        (merge member-data {
          total-votes: new-vote-count,
          engagement-score: new-engagement,
          reputation-score: new-reputation,
          status: new-status,
          last-activity: current-block
        })
      )
    )
    
    (ok true)
  )
)

;; === READ-ONLY FUNCTIONS ===

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members { member: member })
)

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get member sentiment on proposal
(define-read-only (get-member-sentiment (member principal) (proposal-id uint))
  (map-get? member-sentiments { member: member, proposal-id: proposal-id })
)

;; Get member vote on proposal
(define-read-only (get-member-vote (member principal) (proposal-id uint))
  (map-get? member-votes { member: member, proposal-id: proposal-id })
)

;; Get proposal sentiment statistics
(define-read-only (get-proposal-sentiment-stats (proposal-id uint))
  (map-get? proposal-sentiment-stats { proposal-id: proposal-id })
)

;; Calculate DAO health score
(define-read-only (get-dao-health-score)
  (let (
    (total-members-count (var-get total-members))
    (total-proposals-count (var-get total-proposals))
    (total-sentiments (var-get total-sentiment-entries))
  )
    (if (is-eq total-members-count u0)
      u0
      (let (
        (engagement-ratio (/ (* total-sentiments u100) total-members-count))
        (proposal-ratio (if (> total-proposals-count u0) (/ (* total-sentiments u100) total-proposals-count) u0))
        (health-score (/ (+ engagement-ratio proposal-ratio) u2))
      )
        (if (> health-score u1000) u1000 health-score)
      )
    )
  )
)

;; Get member reputation score
(define-read-only (get-member-reputation (member principal))
  (let (
    (member-data (map-get? members { member: member }))
  )
    (match member-data
      member-info (some (get reputation-score member-info))
      none
    )
  )
)

;; Get global statistics
(define-read-only (get-dao-stats)
  (ok {
    total-members: (var-get total-members),
    total-proposals: (var-get total-proposals),
    total-sentiment-entries: (var-get total-sentiment-entries),
    dao-health-score: (get-dao-health-score),
    contract-owner: (var-get contract-owner)
  })
)

;; Check if member can vote (has sufficient reputation)
(define-read-only (can-member-vote (member principal))
  (let (
    (member-data (map-get? members { member: member }))
  )
    (match member-data
      member-info (>= (get reputation-score member-info) MIN-REPUTATION-SCORE)
      false
    )
  )
)

;; Get sentiment trends for a proposal
(define-read-only (get-sentiment-trends (proposal-id uint))
  (let (
    (stats (map-get? proposal-sentiment-stats { proposal-id: proposal-id }))
  )
    (match stats
      sentiment-stats 
        (let (
          (total (+ (+ (+ (+ (get positive-count sentiment-stats) (get neutral-count sentiment-stats)) 
                         (get negative-count sentiment-stats)) (get excited-count sentiment-stats)) 
                   (get concerned-count sentiment-stats)))
        )
          (ok {
            positive-percentage: (if (> total u0) (/ (* (get positive-count sentiment-stats) u100) total) u0),
            neutral-percentage: (if (> total u0) (/ (* (get neutral-count sentiment-stats) u100) total) u0),
            negative-percentage: (if (> total u0) (/ (* (get negative-count sentiment-stats) u100) total) u0),
            excited-percentage: (if (> total u0) (/ (* (get excited-count sentiment-stats) u100) total) u0),
            concerned-percentage: (if (> total u0) (/ (* (get concerned-count sentiment-stats) u100) total) u0),
            total-responses: total
          })
        )
      (err ERR-PROPOSAL-NOT-FOUND)
    )
  )
)
