;; Tribalix Land Registry Contract
;; Digital Tribal Land Rights Registry - Protecting Indigenous Lands
;; This contract manages land parcel registration, ownership, and transfers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-transfer (err u104))
(define-constant err-not-verified-member (err u105))
(define-constant err-invalid-coordinates (err u106))
(define-constant err-land-disputed (err u107))
(define-constant err-insufficient-permissions (err u108))
(define-constant err-invalid-usage-rights (err u109))

;; Land Status Types
(define-constant status-active u1)
(define-constant status-disputed u2)
(define-constant status-transferred u3)
(define-constant status-restricted u4)

;; Land Usage Rights
(define-constant right-residential u1)
(define-constant right-agricultural u2)
(define-constant right-ceremonial u3)
(define-constant right-hunting u4)
(define-constant right-mining u5)
(define-constant right-forestry u6)
(define-constant right-water u7)

;; Data Variables
(define-data-var next-land-id uint u1)
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var dispute-period uint u4320) ;; ~30 days in blocks
(define-data-var min-boundary-points uint u3)
(define-data-var max-boundary-points uint u100)

;; Land Parcels Registry
(define-map land-parcels
  { land-id: uint }
  {
    owner: principal,
    tribal-authority: principal,
    name: (string-ascii 200),
    description: (string-ascii 1000),
    coordinates: (list 100 { lat: int, lon: int }),
    area-hectares: uint,
    usage-rights: (list 10 uint),
    cultural-significance: (string-ascii 500),
    status: uint,
    registered-at: uint,
    last-updated: uint,
    verification-hash: (buff 32)
  }
)

;; Land Ownership History
(define-map ownership-history
  { land-id: uint, sequence: uint }
  {
    previous-owner: (optional principal),
    new-owner: principal,
    transfer-type: (string-ascii 50),
    transfer-date: uint,
    transfer-reason: (string-ascii 200),
    witness-signatures: (list 5 (buff 65)),
    legal-document-hash: (optional (buff 32))
  }
)

;; Land Disputes
(define-map land-disputes
  { dispute-id: uint }
  {
    land-id: uint,
    disputant: principal,
    respondent: principal,
    dispute-type: (string-ascii 100),
    description: (string-ascii 1000),
    evidence-hash: (buff 32),
    filed-at: uint,
    status: (string-ascii 50),
    resolution: (optional (string-ascii 500))
  }
)

;; Verified Tribal Members
(define-map tribal-members
  { member: principal }
  {
    tribal-authority: principal,
    member-id: (string-ascii 100),
    verification-level: uint,
    verified-at: uint,
    can-register-land: bool,
    can-transfer-land: bool,
    cultural-role: (string-ascii 100)
  }
)

;; Land Access Permissions
(define-map access-permissions
  { land-id: uint, granted-to: principal }
  {
    permission-type: uint,
    granted-by: principal,
    granted-at: uint,
    expires-at: (optional uint),
    conditions: (string-ascii 300)
  }
)

;; Counter Variables
(define-data-var next-dispute-id uint u1)
(define-data-var next-history-sequence uint u1)

;; Read-only Functions

;; Get land parcel details
(define-read-only (get-land-parcel (land-id uint))
  (map-get? land-parcels { land-id: land-id })
)

;; Get tribal member verification status
(define-read-only (get-tribal-member (member principal))
  (map-get? tribal-members { member: member })
)

;; Check if member is verified
(define-read-only (is-verified-member (member principal))
  (is-some (get-tribal-member member))
)

;; Get land ownership history
(define-read-only (get-ownership-history (land-id uint) (sequence uint))
  (map-get? ownership-history { land-id: land-id, sequence: sequence })
)

;; Get land dispute details
(define-read-only (get-land-dispute (dispute-id uint))
  (map-get? land-disputes { dispute-id: dispute-id })
)

;; Get access permissions
(define-read-only (get-access-permission (land-id uint) (granted-to principal))
  (map-get? access-permissions { land-id: land-id, granted-to: granted-to })
)

;; Get current land ID
(define-read-only (get-current-land-id)
  (var-get next-land-id)
)

;; Get registration fee
(define-read-only (get-registration-fee)
  (var-get registration-fee)
)

;; Check if coordinates are valid
(define-read-only (validate-coordinates (coordinates (list 100 { lat: int, lon: int })))
  (let (
    (num-points (len coordinates))
  )
    (and
      (>= num-points (var-get min-boundary-points))
      (<= num-points (var-get max-boundary-points))
      (> num-points u0)
    )
  )
)

;; Private Functions

;; Validate usage rights
(define-private (validate-usage-rights (rights (list 10 uint)))
  (let (
    (valid-rights (list right-residential right-agricultural right-ceremonial 
                       right-hunting right-mining right-forestry right-water))
  )
    (fold check-right rights true)
  )
)

;; Helper function to check individual rights
(define-private (check-right (right uint) (valid bool))
  (if valid
    (or (is-eq right right-residential)
        (is-eq right right-agricultural)
        (is-eq right right-ceremonial)
        (is-eq right right-hunting)
        (is-eq right right-mining)
        (is-eq right right-forestry)
        (is-eq right right-water))
    false
  )
)

;; Calculate area from coordinates (simplified)
(define-private (calculate-area (coordinates (list 100 { lat: int, lon: int })))
  ;; Simplified area calculation - in real implementation would use proper geographic formulas
  (let (
    (num-points (len coordinates))
  )
    (* num-points u100) ;; Placeholder calculation
  )
)

;; Public Functions

;; Register tribal member (called by tribal authority)
(define-public (register-tribal-member 
    (member principal)
    (member-id (string-ascii 100))
    (verification-level uint)
    (cultural-role (string-ascii 100))
  )
  (let (
    (caller tx-sender)
  )
    ;; Validate member doesn't already exist
    (asserts! (is-none (get-tribal-member member)) err-already-exists)
    
    ;; Register the member
    (map-set tribal-members
      { member: member }
      {
        tribal-authority: caller,
        member-id: member-id,
        verification-level: verification-level,
        verified-at: burn-block-height,
        can-register-land: (>= verification-level u2),
        can-transfer-land: (>= verification-level u1),
        cultural-role: cultural-role
      }
    )
    
    (ok member)
  )
)

;; Register new land parcel
(define-public (register-land
    (name (string-ascii 200))
    (description (string-ascii 1000))
    (coordinates (list 100 { lat: int, lon: int }))
    (usage-rights (list 10 uint))
    (cultural-significance (string-ascii 500))
    (verification-hash (buff 32))
  )
  (let (
    (land-id (var-get next-land-id))
    (owner tx-sender)
    (member-info (unwrap! (get-tribal-member owner) err-not-verified-member))
  )
    ;; Validate member can register land
    (asserts! (get can-register-land member-info) err-insufficient-permissions)
    
    ;; Validate coordinates
    (asserts! (validate-coordinates coordinates) err-invalid-coordinates)
    
    ;; Validate usage rights
    (asserts! (validate-usage-rights usage-rights) err-invalid-usage-rights)
    
    ;; Calculate area
    (let (
      (area (calculate-area coordinates))
    )
      ;; Register the land parcel
      (map-set land-parcels
        { land-id: land-id }
        {
          owner: owner,
          tribal-authority: (get tribal-authority member-info),
          name: name,
          description: description,
          coordinates: coordinates,
          area-hectares: area,
          usage-rights: usage-rights,
          cultural-significance: cultural-significance,
          status: status-active,
          registered-at: burn-block-height,
          last-updated: burn-block-height,
          verification-hash: verification-hash
        }
      )
      
      ;; Record initial ownership history
      (map-set ownership-history
        { land-id: land-id, sequence: u1 }
        {
          previous-owner: none,
          new-owner: owner,
          transfer-type: "initial-registration",
          transfer-date: burn-block-height,
          transfer-reason: "Land registration by verified tribal member",
          witness-signatures: (list),
          legal-document-hash: (some verification-hash)
        }
      )
      
      ;; Increment land ID
      (var-set next-land-id (+ land-id u1))
      
      (ok land-id)
    )
  )
)

;; Transfer land ownership
(define-public (transfer-land
    (land-id uint)
    (new-owner principal)
    (transfer-reason (string-ascii 200))
    (witness-signatures (list 5 (buff 65)))
    (legal-document-hash (optional (buff 32)))
  )
  (let (
    (land-info (unwrap! (get-land-parcel land-id) err-not-found))
    (current-owner (get owner land-info))
    (current-sequence (var-get next-history-sequence))
  )
    ;; Validate caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    
    ;; Validate land is not disputed
    (asserts! (not (is-eq (get status land-info) status-disputed)) err-land-disputed)
    
    ;; Validate new owner is verified member
    (let (
      (new-owner-info (unwrap! (get-tribal-member new-owner) err-not-verified-member))
    )
      (asserts! (get can-transfer-land new-owner-info) err-insufficient-permissions)
      
      ;; Update land ownership
      (map-set land-parcels
        { land-id: land-id }
        (merge land-info {
          owner: new-owner,
          status: status-transferred,
          last-updated: burn-block-height
        })
      )
      
      ;; Record ownership history
      (map-set ownership-history
        { land-id: land-id, sequence: current-sequence }
        {
          previous-owner: (some current-owner),
          new-owner: new-owner,
          transfer-type: "ownership-transfer",
          transfer-date: burn-block-height,
          transfer-reason: transfer-reason,
          witness-signatures: witness-signatures,
          legal-document-hash: legal-document-hash
        }
      )
      
      ;; Increment sequence counter
      (var-set next-history-sequence (+ current-sequence u1))
      
      (ok true)
    )
  )
)

;; File land dispute
(define-public (file-dispute
    (land-id uint)
    (dispute-type (string-ascii 100))
    (description (string-ascii 1000))
    (evidence-hash (buff 32))
  )
  (let (
    (dispute-id (var-get next-dispute-id))
    (land-info (unwrap! (get-land-parcel land-id) err-not-found))
    (disputant tx-sender)
  )
    ;; Validate disputant is verified member
    (asserts! (is-verified-member disputant) err-not-verified-member)
    
    ;; Create dispute record
    (map-set land-disputes
      { dispute-id: dispute-id }
      {
        land-id: land-id,
        disputant: disputant,
        respondent: (get owner land-info),
        dispute-type: dispute-type,
        description: description,
        evidence-hash: evidence-hash,
        filed-at: burn-block-height,
        status: "active",
        resolution: none
      }
    )
    
    ;; Update land status to disputed
    (map-set land-parcels
      { land-id: land-id }
      (merge land-info {
        status: status-disputed,
        last-updated: burn-block-height
      })
    )
    
    ;; Increment dispute ID
    (var-set next-dispute-id (+ dispute-id u1))
    
    (ok dispute-id)
  )
)

;; Grant access permission
(define-public (grant-access
    (land-id uint)
    (granted-to principal)
    (permission-type uint)
    (expires-at (optional uint))
    (conditions (string-ascii 300))
  )
  (let (
    (land-info (unwrap! (get-land-parcel land-id) err-not-found))
    (owner (get owner land-info))
  )
    ;; Validate caller is land owner
    (asserts! (is-eq tx-sender owner) err-unauthorized)
    
    ;; Validate grantee is verified member
    (asserts! (is-verified-member granted-to) err-not-verified-member)
    
    ;; Validate permission type
    (asserts! (and (>= permission-type right-residential) (<= permission-type right-water)) err-invalid-usage-rights)
    
    ;; Grant permission
    (map-set access-permissions
      { land-id: land-id, granted-to: granted-to }
      {
        permission-type: permission-type,
        granted-by: owner,
        granted-at: burn-block-height,
        expires-at: expires-at,
        conditions: conditions
      }
    )
    
    (ok true)
  )
)

;; Administrative Functions

;; Set registration fee (owner only)
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

;; Resolve dispute (owner only)
(define-public (resolve-dispute
    (dispute-id uint)
    (resolution (string-ascii 500))
    (land-status uint)
  )
  (let (
    (dispute-info (unwrap! (get-land-dispute dispute-id) err-not-found))
    (land-id (get land-id dispute-info))
    (land-info (unwrap! (get-land-parcel land-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update dispute status
    (map-set land-disputes
      { dispute-id: dispute-id }
      (merge dispute-info {
        status: "resolved",
        resolution: (some resolution)
      })
    )
    
    ;; Update land status
    (map-set land-parcels
      { land-id: land-id }
      (merge land-info {
        status: land-status,
        last-updated: burn-block-height
      })
    )
    
    (ok true)
  )
)

