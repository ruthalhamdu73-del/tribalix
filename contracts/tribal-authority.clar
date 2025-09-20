;; Tribalix Tribal Authority Contract
;; Digital Tribal Land Rights Registry - Managing Tribal Verification and Governance
;; This contract manages tribal authority registration and member verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-invalid-authority (err u204))
(define-constant err-not-recognized (err u205))
(define-constant err-insufficient-endorsements (err u206))
(define-constant err-invalid-governance-action (err u207))
(define-constant err-expired-authority (err u208))
(define-constant err-invalid-proposal (err u209))

;; Authority Status Types
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-suspended u3)
(define-constant status-revoked u4)

;; Verification Levels
(define-constant verification-basic u1)
(define-constant verification-standard u2)
(define-constant verification-elder u3)
(define-constant verification-chief u4)

;; Governance Actions
(define-constant action-member-verification u1)
(define-constant action-land-registration u2)
(define-constant action-dispute-resolution u3)
(define-constant action-cultural-site u4)

;; Data Variables
(define-data-var next-authority-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var min-endorsements uint u3)
(define-data-var recognition-period uint u8640) ;; ~60 days
(define-data-var governance-threshold uint u5)

;; Tribal Authorities Registry
(define-map tribal-authorities
  { authority-id: uint }
  {
    authority-address: principal,
    tribe-name: (string-ascii 200),
    traditional-name: (string-ascii 200),
    territory-description: (string-ascii 500),
    cultural-protocols: (string-ascii 1000),
    contact-info: (string-ascii 300),
    website: (optional (string-ascii 100)),
    status: uint,
    registered-at: uint,
    recognized-at: (optional uint),
    last-activity: uint,
    endorsement-count: uint,
    member-count: uint,
    governance-power: uint
  }
)

;; Authority Endorsements
(define-map authority-endorsements
  { authority-id: uint, endorser: principal }
  {
    endorser-authority-id: uint,
    endorsement-type: (string-ascii 100),
    endorsement-reason: (string-ascii 500),
    endorsed-at: uint,
    is-active: bool
  }
)

;; Tribal Members Verified by Authorities
(define-map verified-members
  { member: principal, authority-id: uint }
  {
    member-name: (string-ascii 200),
    verification-level: uint,
    verification-date: uint,
    verification-documents: (buff 32),
    cultural-lineage: (string-ascii 300),
    ceremonial-roles: (list 10 (string-ascii 100)),
    land-rights: (list 20 uint),
    is-active: bool
  }
)

;; Governance Proposals
(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer-authority: uint,
    proposal-type: uint,
    title: (string-ascii 200),
    description: (string-ascii 1000),
    affected-member: (optional principal),
    affected-land: (optional uint),
    proposed-at: uint,
    voting-ends: uint,
    yes-votes: uint,
    no-votes: uint,
    abstain-votes: uint,
    status: (string-ascii 50),
    resolution: (optional (string-ascii 500))
  }
)

;; Governance Votes
(define-map governance-votes
  { proposal-id: uint, voter-authority: uint }
  {
    vote-type: (string-ascii 10),
    voted-at: uint,
    voting-power: uint,
    rationale: (optional (string-ascii 300))
  }
)

;; Cultural Heritage Sites
(define-map cultural-sites
  { site-id: uint }
  {
    managing-authority: uint,
    site-name: (string-ascii 200),
    site-type: (string-ascii 100),
    location-description: (string-ascii 500),
    cultural-significance: (string-ascii 1000),
    access-restrictions: (string-ascii 500),
    preservation-status: (string-ascii 100),
    registered-at: uint,
    protection-level: uint
  }
)

;; Counter Variables
(define-data-var next-site-id uint u1)

;; Read-only Functions

;; Get tribal authority details
(define-read-only (get-tribal-authority (authority-id uint))
  (map-get? tribal-authorities { authority-id: authority-id })
)

;; Check if authority is recognized
(define-read-only (is-recognized-authority (authority-id uint))
  (match (get-tribal-authority authority-id)
    authority (is-eq (get status authority) status-active)
    false
  )
)

;; Get verified member details
(define-read-only (get-verified-member (member principal) (authority-id uint))
  (map-get? verified-members { member: member, authority-id: authority-id })
)

;; Check if member is verified by any authority
(define-read-only (is-member-verified (member principal) (authority-id uint))
  (match (get-verified-member member authority-id)
    member-info (get is-active member-info)
    false
  )
)

;; Get governance proposal
(define-read-only (get-governance-proposal (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

;; Get cultural site information
(define-read-only (get-cultural-site (site-id uint))
  (map-get? cultural-sites { site-id: site-id })
)

;; Get authority endorsement
(define-read-only (get-authority-endorsement (authority-id uint) (endorser principal))
  (map-get? authority-endorsements { authority-id: authority-id, endorser: endorser })
)

;; Get current authority ID
(define-read-only (get-current-authority-id)
  (var-get next-authority-id)
)

;; Get governance vote
(define-read-only (get-governance-vote (proposal-id uint) (voter-authority uint))
  (map-get? governance-votes { proposal-id: proposal-id, voter-authority: voter-authority })
)

;; Private Functions

;; Validate authority registration data
(define-private (validate-authority-data 
    (tribe-name (string-ascii 200))
    (territory-description (string-ascii 500))
  )
  (and
    (> (len tribe-name) u0)
    (> (len territory-description) u0)
  )
)

;; Check if member has sufficient verification level
(define-private (has-sufficient-verification (member principal) (authority-id uint) (required-level uint))
  (match (get-verified-member member authority-id)
    member-info (>= (get verification-level member-info) required-level)
    false
  )
)

;; Calculate governance voting power
(define-private (calculate-voting-power (authority-id uint))
  (match (get-tribal-authority authority-id)
    authority (+ (get member-count authority) (get endorsement-count authority))
    u0
  )
)

;; Public Functions

;; Register new tribal authority
(define-public (register-tribal-authority
    (tribe-name (string-ascii 200))
    (traditional-name (string-ascii 200))
    (territory-description (string-ascii 500))
    (cultural-protocols (string-ascii 1000))
    (contact-info (string-ascii 300))
    (website (optional (string-ascii 100)))
  )
  (let (
    (authority-id (var-get next-authority-id))
    (caller tx-sender)
  )
    ;; Validate registration data
    (asserts! (validate-authority-data tribe-name territory-description) err-invalid-authority)
    
    ;; Register the tribal authority
    (map-set tribal-authorities
      { authority-id: authority-id }
      {
        authority-address: caller,
        tribe-name: tribe-name,
        traditional-name: traditional-name,
        territory-description: territory-description,
        cultural-protocols: cultural-protocols,
        contact-info: contact-info,
        website: website,
        status: status-pending,
        registered-at: burn-block-height,
        recognized-at: none,
        last-activity: burn-block-height,
        endorsement-count: u0,
        member-count: u0,
        governance-power: u1
      }
    )
    
    ;; Increment authority ID
    (var-set next-authority-id (+ authority-id u1))
    
    (ok authority-id)
  )
)

;; Endorse tribal authority
(define-public (endorse-authority
    (authority-id uint)
    (endorsement-type (string-ascii 100))
    (endorsement-reason (string-ascii 500))
  )
  (let (
    (endorser tx-sender)
    (authority-info (unwrap! (get-tribal-authority authority-id) err-not-found))
  )
    ;; Validate endorser is a recognized authority
    ;; For simplicity, allowing any principal to endorse initially
    ;; In production, would verify endorser authority status
    
    ;; Check if already endorsed
    (asserts! (is-none (get-authority-endorsement authority-id endorser)) err-already-exists)
    
    ;; Add endorsement
    (map-set authority-endorsements
      { authority-id: authority-id, endorser: endorser }
      {
        endorser-authority-id: u0, ;; Simplified for MVP
        endorsement-type: endorsement-type,
        endorsement-reason: endorsement-reason,
        endorsed-at: burn-block-height,
        is-active: true
      }
    )
    
    ;; Update endorsement count
    (let (
      (new-count (+ (get endorsement-count authority-info) u1))
    )
      (map-set tribal-authorities
        { authority-id: authority-id }
        (merge authority-info {
          endorsement-count: new-count,
          last-activity: burn-block-height,
          status: (if (>= new-count (var-get min-endorsements)) status-active status-pending)
        })
      )
    )
    
    (ok true)
  )
)

;; Verify tribal member
(define-public (verify-member
    (member principal)
    (member-name (string-ascii 200))
    (verification-level uint)
    (verification-documents (buff 32))
    (cultural-lineage (string-ascii 300))
    (ceremonial-roles (list 10 (string-ascii 100)))
  )
  (let (
    (authority-caller tx-sender)
  )
    ;; Find authority ID for caller - simplified lookup
    ;; In production, would have better authority resolution
    (let (
      (authority-id u1) ;; Simplified for MVP
    )
      ;; Validate caller is recognized authority
      (asserts! (is-recognized-authority authority-id) err-not-recognized)
      
      ;; Validate verification level
      (asserts! (and (>= verification-level verification-basic) 
                    (<= verification-level verification-chief)) err-invalid-authority)
      
      ;; Verify the member
      (map-set verified-members
        { member: member, authority-id: authority-id }
        {
          member-name: member-name,
          verification-level: verification-level,
          verification-date: burn-block-height,
          verification-documents: verification-documents,
          cultural-lineage: cultural-lineage,
          ceremonial-roles: ceremonial-roles,
          land-rights: (list),
          is-active: true
        }
      )
      
      ;; Update authority member count
      (match (get-tribal-authority authority-id)
        authority-info
          (map-set tribal-authorities
            { authority-id: authority-id }
            (merge authority-info {
              member-count: (+ (get member-count authority-info) u1),
              last-activity: burn-block-height
            })
          )
        false
      )
      
      (ok member)
    )
  )
)

;; Create governance proposal
(define-public (create-governance-proposal
    (proposal-type uint)
    (title (string-ascii 200))
    (description (string-ascii 1000))
    (affected-member (optional principal))
    (affected-land (optional uint))
    (voting-period-blocks uint)
  )
  (let (
    (proposal-id (var-get next-proposal-id))
    (proposer-authority u1) ;; Simplified authority lookup
    (voting-ends (+ burn-block-height voting-period-blocks))
  )
    ;; Validate proposer authority
    (asserts! (is-recognized-authority proposer-authority) err-not-recognized)
    
    ;; Validate proposal type
    (asserts! (and (>= proposal-type action-member-verification) 
                  (<= proposal-type action-cultural-site)) err-invalid-proposal)
    
    ;; Create proposal
    (map-set governance-proposals
      { proposal-id: proposal-id }
      {
        proposer-authority: proposer-authority,
        proposal-type: proposal-type,
        title: title,
        description: description,
        affected-member: affected-member,
        affected-land: affected-land,
        proposed-at: burn-block-height,
        voting-ends: voting-ends,
        yes-votes: u0,
        no-votes: u0,
        abstain-votes: u0,
        status: "active",
        resolution: none
      }
    )
    
    ;; Increment proposal ID
    (var-set next-proposal-id (+ proposal-id u1))
    
    (ok proposal-id)
  )
)

;; Vote on governance proposal
(define-public (vote-on-proposal
    (proposal-id uint)
    (vote-type (string-ascii 10))
    (rationale (optional (string-ascii 300)))
  )
  (let (
    (voter-authority u1) ;; Simplified authority lookup
    (proposal-info (unwrap! (get-governance-proposal proposal-id) err-not-found))
    (voting-power (calculate-voting-power voter-authority))
  )
    ;; Validate voter authority
    (asserts! (is-recognized-authority voter-authority) err-not-recognized)
    
    ;; Validate voting is still active
    (asserts! (< burn-block-height (get voting-ends proposal-info)) err-invalid-governance-action)
    
    ;; Check if already voted
    (asserts! (is-none (get-governance-vote proposal-id voter-authority)) err-already-exists)
    
    ;; Record vote
    (map-set governance-votes
      { proposal-id: proposal-id, voter-authority: voter-authority }
      {
        vote-type: vote-type,
        voted-at: burn-block-height,
        voting-power: voting-power,
        rationale: rationale
      }
    )
    
    ;; Update proposal vote counts
    (let (
      (updated-proposal
        (if (is-eq vote-type "yes")
          (merge proposal-info { yes-votes: (+ (get yes-votes proposal-info) voting-power) })
          (if (is-eq vote-type "no")
            (merge proposal-info { no-votes: (+ (get no-votes proposal-info) voting-power) })
            (merge proposal-info { abstain-votes: (+ (get abstain-votes proposal-info) voting-power) })
          )
        )
      )
    )
      (map-set governance-proposals
        { proposal-id: proposal-id }
        updated-proposal
      )
    )
    
    (ok true)
  )
)

;; Register cultural heritage site
(define-public (register-cultural-site
    (site-name (string-ascii 200))
    (site-type (string-ascii 100))
    (location-description (string-ascii 500))
    (cultural-significance (string-ascii 1000))
    (access-restrictions (string-ascii 500))
    (protection-level uint)
  )
  (let (
    (site-id (var-get next-site-id))
    (managing-authority u1) ;; Simplified authority lookup
  )
    ;; Validate caller is recognized authority
    (asserts! (is-recognized-authority managing-authority) err-not-recognized)
    
    ;; Register cultural site
    (map-set cultural-sites
      { site-id: site-id }
      {
        managing-authority: managing-authority,
        site-name: site-name,
        site-type: site-type,
        location-description: location-description,
        cultural-significance: cultural-significance,
        access-restrictions: access-restrictions,
        preservation-status: "protected",
        registered-at: burn-block-height,
        protection-level: protection-level
      }
    )
    
    ;; Increment site ID
    (var-set next-site-id (+ site-id u1))
    
    (ok site-id)
  )
)

;; Administrative Functions

;; Recognize tribal authority (owner only)
(define-public (recognize-authority (authority-id uint))
  (let (
    (authority-info (unwrap! (get-tribal-authority authority-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update authority status
    (map-set tribal-authorities
      { authority-id: authority-id }
      (merge authority-info {
        status: status-active,
        recognized-at: (some burn-block-height)
      })
    )
    
    (ok true)
  )
)

;; Set minimum endorsements (owner only)
(define-public (set-min-endorsements (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-endorsements new-min)
    (ok true)
  )
)

