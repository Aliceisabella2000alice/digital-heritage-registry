;; Digital Heritage Registry - Core Contract
;; Preserving cultural artifacts and historical documents on the blockchain

;; ====================================
;; Constants
;; ====================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTIFACT-NOT-FOUND (err u101))
(define-constant ERR-ARTIFACT-EXISTS (err u102))
(define-constant ERR-INVALID-OWNER (err u103))
(define-constant ERR-NOT-CUSTODIAN (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-ARTIFACT-DISPUTED (err u106))
(define-constant ERR-INVALID-PARAMS (err u107))
(define-constant ERR-TRANSFER-TO-SELF (err u108))
(define-constant ERR-CUSTODIAN-EXISTS (err u109))

;; Artifact status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-ARCHIVED u2)
(define-constant STATUS-DISPUTED u3)
(define-constant STATUS-VERIFIED u4)

;; ====================================
;; Data Variables
;; ====================================

(define-data-var artifact-counter uint u0)
(define-data-var total-transfers uint u0)
(define-data-var total-authentications uint u0)

;; ====================================
;; Data Maps
;; ====================================

;; Main artifact registry
(define-map artifacts
  { artifact-id: uint }
  {
    title: (string-ascii 100),
    creator: (string-ascii 100),
    origin-date: (string-ascii 50),
    description: (string-utf8 500),
    category: (string-ascii 50),
    owner: principal,
    registrar: principal,
    registration-height: uint,
    status: uint,
    provenance-hash: (buff 32),
    artifact-type: (string-ascii 50)
  }
)

;; Ownership transfer history
(define-map ownership-history
  { artifact-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    transfer-note: (string-utf8 200),
    verification-status: bool
  }
)

;; Track transfer count per artifact
(define-map artifact-transfer-count
  { artifact-id: uint }
  { count: uint }
)

;; Custodial permissions
(define-map custodians
  { artifact-id: uint, custodian: principal }
  {
    granted-by: principal,
    granted-at: uint,
    permissions: (string-ascii 100),
    is-active: bool
  }
)

;; Authentication records
(define-map authentications
  { artifact-id: uint, authentication-id: uint }
  {
    authenticator: principal,
    authentication-date: uint,
    authentication-method: (string-ascii 100),
    result: bool,
    notes: (string-utf8 300)
  }
)

;; Track authentication count per artifact
(define-map artifact-authentication-count
  { artifact-id: uint }
  { count: uint }
)

;; Artifact metadata extensions
(define-map artifact-metadata
  { artifact-id: uint }
  {
    physical-location: (string-ascii 100),
    estimated-value: uint,
    condition-report: (string-utf8 300),
    exhibition-history: (string-utf8 400),
    last-updated: uint
  }
)

;; ====================================
;; Private Functions
;; ====================================

(define-private (is-valid-status (status uint))
  (or 
    (is-eq status STATUS-ACTIVE)
    (or (is-eq status STATUS-ARCHIVED)
        (or (is-eq status STATUS-DISPUTED)
            (is-eq status STATUS-VERIFIED)))))

(define-private (increment-artifact-counter)
  (let ((current (var-get artifact-counter)))
    (var-set artifact-counter (+ current u1))
    current))

(define-private (get-transfer-count (artifact-id uint))
  (default-to u0 
    (get count (map-get? artifact-transfer-count { artifact-id: artifact-id }))))

(define-private (get-authentication-count (artifact-id uint))
  (default-to u0 
    (get count (map-get? artifact-authentication-count { artifact-id: artifact-id }))))

;; ====================================
;; Public Functions
;; ====================================

;; Register a new artifact
(define-public (register-artifact
  (title (string-ascii 100))
  (creator (string-ascii 100))
  (origin-date (string-ascii 50))
  (description (string-utf8 500))
  (category (string-ascii 50))
  (provenance-hash (buff 32))
  (artifact-type (string-ascii 50)))
  (let
    (
      (new-artifact-id (+ (var-get artifact-counter) u1))
      (registrar tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len creator) u0) ERR-INVALID-PARAMS)
    
    ;; Register the artifact
    (map-set artifacts
      { artifact-id: new-artifact-id }
      {
        title: title,
        creator: creator,
        origin-date: origin-date,
        description: description,
        category: category,
        owner: registrar,
        registrar: registrar,
        registration-height: stacks-block-height,
        status: STATUS-ACTIVE,
        provenance-hash: provenance-hash,
        artifact-type: artifact-type
      }
    )
    
    ;; Initialize transfer count
    (map-set artifact-transfer-count
      { artifact-id: new-artifact-id }
      { count: u0 }
    )
    
    ;; Initialize authentication count
    (map-set artifact-authentication-count
      { artifact-id: new-artifact-id }
      { count: u0 }
    )
    
    (var-set artifact-counter new-artifact-id)
    (ok new-artifact-id)))

;; Transfer ownership of an artifact
(define-public (transfer-artifact
  (artifact-id uint)
  (new-owner principal)
  (transfer-note (string-utf8 200)))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
      (transfer-index (get-transfer-count artifact-id))
    )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq new-owner current-owner)) ERR-TRANSFER-TO-SELF)
    (asserts! (not (is-eq (get status artifact) STATUS-DISPUTED)) ERR-ARTIFACT-DISPUTED)
    
    ;; Update ownership
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact { owner: new-owner })
    )
    
    ;; Record transfer history
    (map-set ownership-history
      { artifact-id: artifact-id, transfer-index: transfer-index }
      {
        from-owner: current-owner,
        to-owner: new-owner,
        transfer-date: stacks-block-height,
        transfer-note: transfer-note,
        verification-status: true
      }
    )
    
    ;; Increment transfer count
    (map-set artifact-transfer-count
      { artifact-id: artifact-id }
      { count: (+ transfer-index u1) }
    )
    
    (var-set total-transfers (+ (var-get total-transfers) u1))
    (ok true)))

;; Grant custodial permissions
(define-public (grant-custodian
  (artifact-id uint)
  (custodian principal)
  (permissions (string-ascii 100)))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
    )
    ;; Only owner can grant custodial permissions
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq custodian current-owner)) ERR-INVALID-PARAMS)
    
    ;; Check if custodian already exists
    (asserts! (is-none (map-get? custodians { artifact-id: artifact-id, custodian: custodian })) 
              ERR-CUSTODIAN-EXISTS)
    
    (map-set custodians
      { artifact-id: artifact-id, custodian: custodian }
      {
        granted-by: current-owner,
        granted-at: stacks-block-height,
        permissions: permissions,
        is-active: true
      }
    )
    (ok true)))

;; Revoke custodial permissions
(define-public (revoke-custodian
  (artifact-id uint)
  (custodian principal))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
      (custodian-record (unwrap! (map-get? custodians { artifact-id: artifact-id, custodian: custodian }) 
                                 ERR-NOT-CUSTODIAN))
    )
    ;; Only owner can revoke
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    
    (map-set custodians
      { artifact-id: artifact-id, custodian: custodian }
      (merge custodian-record { is-active: false })
    )
    (ok true)))

;; Add authentication record
(define-public (add-authentication
  (artifact-id uint)
  (authentication-method (string-ascii 100))
  (result bool)
  (notes (string-utf8 300)))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (auth-count (get-authentication-count artifact-id))
    )
    ;; Only owner or active custodian can add authentication
    (asserts! 
      (or (is-eq tx-sender (get owner artifact))
          (is-some (map-get? custodians { artifact-id: artifact-id, custodian: tx-sender })))
      ERR-NOT-AUTHORIZED)
    
    (map-set authentications
      { artifact-id: artifact-id, authentication-id: auth-count }
      {
        authenticator: tx-sender,
        authentication-date: stacks-block-height,
        authentication-method: authentication-method,
        result: result,
        notes: notes
      }
    )
    
    ;; Increment authentication count
    (map-set artifact-authentication-count
      { artifact-id: artifact-id }
      { count: (+ auth-count u1) }
    )
    
    (var-set total-authentications (+ (var-get total-authentications) u1))
    (ok auth-count)))

;; Update artifact status
(define-public (update-artifact-status
  (artifact-id uint)
  (new-status uint))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact { status: new-status })
    )
    (ok true)))

;; Update artifact metadata
(define-public (update-metadata
  (artifact-id uint)
  (physical-location (string-ascii 100))
  (estimated-value uint)
  (condition-report (string-utf8 300))
  (exhibition-history (string-utf8 400)))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner artifact)) ERR-NOT-AUTHORIZED)
    
    (map-set artifact-metadata
      { artifact-id: artifact-id }
      {
        physical-location: physical-location,
        estimated-value: estimated-value,
        condition-report: condition-report,
        exhibition-history: exhibition-history,
        last-updated: stacks-block-height
      }
    )
    (ok true)))

;; ====================================
;; Read-Only Functions
;; ====================================

;; Get artifact details
(define-read-only (get-artifact (artifact-id uint))
  (map-get? artifacts { artifact-id: artifact-id }))

;; Get artifact owner
(define-read-only (get-artifact-owner (artifact-id uint))
  (match (map-get? artifacts { artifact-id: artifact-id })
    artifact (ok (get owner artifact))
    ERR-ARTIFACT-NOT-FOUND))

;; Get transfer history
(define-read-only (get-transfer-history (artifact-id uint) (transfer-index uint))
  (map-get? ownership-history { artifact-id: artifact-id, transfer-index: transfer-index }))

;; Get custodian info
(define-read-only (get-custodian-info (artifact-id uint) (custodian principal))
  (map-get? custodians { artifact-id: artifact-id, custodian: custodian }))

;; Get authentication record
(define-read-only (get-authentication (artifact-id uint) (authentication-id uint))
  (map-get? authentications { artifact-id: artifact-id, authentication-id: authentication-id }))

;; Get artifact metadata
(define-read-only (get-artifact-metadata (artifact-id uint))
  (map-get? artifact-metadata { artifact-id: artifact-id }))

;; Get total artifacts registered
(define-read-only (get-total-artifacts)
  (ok (var-get artifact-counter)))

;; Get total transfers
(define-read-only (get-total-transfers)
  (ok (var-get total-transfers)))

;; Get total authentications
(define-read-only (get-total-authentications)
  (ok (var-get total-authentications)))

;; Get artifact transfer count
(define-read-only (get-artifact-transfer-count (artifact-id uint))
  (ok (get-transfer-count artifact-id)))

;; Get artifact authentication count
(define-read-only (get-artifact-authentication-count (artifact-id uint))
  (ok (get-authentication-count artifact-id)))

;; Check if custodian is active
(define-read-only (is-active-custodian (artifact-id uint) (custodian principal))
  (match (map-get? custodians { artifact-id: artifact-id, custodian: custodian })
    record (ok (get is-active record))
    (ok false)))

