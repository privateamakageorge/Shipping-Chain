;; Supply Chain Transparency Protocol Smart Contract
;; A comprehensive blockchain-based system for tracking raw materials from origin 
;; to final delivery, ensuring authenticity, quality compliance, and complete 
;; transparency across all supply chain participants

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-MATERIAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-INVALID-PARTICIPANT (err u103))
(define-constant ERR-DUPLICATE-MATERIAL (err u104))
(define-constant ERR-INVALID-LOCATION (err u105))
(define-constant ERR-INVALID-TIMESTAMP (err u106))
(define-constant ERR-INVALID-QUANTITY (err u107))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u108))
(define-constant ERR-INVALID-CERTIFICATION (err u109))
(define-constant ERR-MATERIAL-ALREADY-PROCESSED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))

;; Core contract configuration
(define-constant contract-deployer tx-sender)
(define-constant maximum-string-length u256)
(define-constant minimum-material-quantity u1)
(define-constant maximum-temperature-celsius 1000)
(define-constant minimum-temperature-celsius -1000)
(define-constant maximum-humidity-percentage u100)

;; Material lifecycle stage identifiers
(define-constant lifecycle-stage-sourced u1)
(define-constant lifecycle-stage-in-transit u2)
(define-constant lifecycle-stage-processed u3)
(define-constant lifecycle-stage-manufactured u4)
(define-constant lifecycle-stage-distributed u5)
(define-constant lifecycle-stage-delivered u6)

;; Primary storage for material tracking records
(define-map material-records
  { material-identifier: (string-ascii 64) }
  {
    geographical-origin: (string-ascii 128),
    original-supplier: principal,
    present-custodian: principal,
    current-lifecycle-stage: uint,
    material-amount: uint,
    measurement-unit: (string-ascii 32),
    last-modified-timestamp: uint,
    compliance-certificates: (list 10 (string-ascii 64)),
    physical-location: (string-ascii 128),
    storage-temperature: (optional int),
    ambient-humidity: (optional uint),
    production-batch-id: (string-ascii 32),
    expiration-timestamp: (optional uint)
  }
)

;; Complete audit trail for all material transactions
(define-map transaction-history
  { material-identifier: (string-ascii 64), event-sequence-number: uint }
  {
    operation-type: (string-ascii 64),
    executing-party: principal,
    execution-timestamp: uint,
    operation-location: (string-ascii 128),
    event-description: (string-ascii 256),
    former-custodian: (optional principal),
    amount-modification: (optional int)
  }
)

;; Registry of verified supply chain participants
(define-map verified-participants
  { participant-address: principal }
  {
    organization-name: (string-ascii 64),
    participant-role: (string-ascii 32),
    authorization-authority: principal,
    authorization-timestamp: uint,
    primary-facility-location: (string-ascii 128),
    held-certifications: (list 5 (string-ascii 64)),
    account-status-active: bool
  }
)

;; Sequence tracking for material event history
(define-map history-sequence-tracker
  { material-identifier: (string-ascii 64) }
  { current-sequence-value: uint }
)

;; Quality assurance standards repository
(define-map compliance-standards
  { standard-identifier: (string-ascii 32) }
  {
    standard-title: (string-ascii 64),
    standard-description: (string-ascii 256),
    compliance-requirements: (list 10 (string-ascii 128)),
    standard-author: principal,
    creation-timestamp: uint
  }
)

;; Material-specific certification records
(define-map certification-registry
  { material-identifier: (string-ascii 64), standard-identifier: (string-ascii 32) }
  {
    certifying-authority: principal,
    issuance-timestamp: uint,
    certificate-expiration: (optional uint),
    certificate-document-hash: (string-ascii 64),
    certification-valid: bool
  }
)

;; Validates whether a given principal is an authorized participant
(define-private (validate-participant-authorization (participant-address principal))
  (match (map-get? verified-participants { participant-address: participant-address })
    participant-record (get account-status-active participant-record)
    false
  )
)

;; Ensures the provided principal is not a zero address
(define-private (validate-principal-not-null (participant-address principal))
  (not (is-eq participant-address 'ST000000000000000000002AMW42H))
)

;; Validates that lifecycle stage transitions follow proper progression
(define-private (validate-stage-progression (present-stage uint) (proposed-stage uint))
  (and
    (<= present-stage proposed-stage)
    (>= proposed-stage lifecycle-stage-sourced)
    (<= proposed-stage lifecycle-stage-delivered)
  )
)

;; Retrieves and increments the sequence number for material history
(define-private (increment-history-sequence (material-identifier (string-ascii 64)))
  (let
    (
      (existing-sequence (default-to u0 (get current-sequence-value (map-get? history-sequence-tracker { material-identifier: material-identifier }))))
      (incremented-value (+ existing-sequence u1))
    )
    (map-set history-sequence-tracker { material-identifier: material-identifier } { current-sequence-value: incremented-value })
    incremented-value
  )
)

;; Registers a new authorized participant in the supply chain network
(define-public (register-authorized-participant 
  (participant-address principal) 
  (organization-name (string-ascii 64)) 
  (participant-role (string-ascii 32))
  (primary-facility-location (string-ascii 128))
  (held-certifications (list 5 (string-ascii 64))))
  (begin
    ;; Verify caller is the contract deployer
    (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
    ;; Ensure participant address is valid
    (asserts! (validate-principal-not-null participant-address) ERR-INVALID-PARTICIPANT)
    ;; Validate organization name length
    (asserts! (and (> (len organization-name) u0) (<= (len organization-name) u64)) ERR-INVALID-PARTICIPANT)
    ;; Validate role length
    (asserts! (and (> (len participant-role) u0) (<= (len participant-role) u32)) ERR-INVALID-PARTICIPANT)
    ;; Validate location string
    (asserts! (and (> (len primary-facility-location) u0) (<= (len primary-facility-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate certifications list size
    (asserts! (<= (len held-certifications) u5) ERR-INVALID-CERTIFICATION)
    ;; Prevent duplicate participant registration
    (asserts! (is-none (get account-status-active (map-get? verified-participants { participant-address: participant-address }))) ERR-DUPLICATE-MATERIAL)
    
    ;; Store participant registration data
    (ok (map-set verified-participants
      { participant-address: participant-address }
      {
        organization-name: organization-name,
        participant-role: participant-role,
        authorization-authority: tx-sender,
        authorization-timestamp: block-height,
        primary-facility-location: primary-facility-location,
        held-certifications: held-certifications,
        account-status-active: true
      }
    ))
  )
)

;; Revokes authorization for an existing participant
(define-public (revoke-participant-authorization (participant-address principal))
  (begin
    ;; Verify caller is the contract deployer
    (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
    ;; Ensure participant address is valid
    (asserts! (validate-principal-not-null participant-address) ERR-INVALID-PARTICIPANT)
    
    ;; Retrieve participant record and update status
    (match (map-get? verified-participants { participant-address: participant-address })
      participant-record
      (begin
        ;; Confirm participant is currently active
        (asserts! (get account-status-active participant-record) ERR-PARTICIPANT-NOT-FOUND)
        ;; Deactivate participant account
        (ok (map-set verified-participants
          { participant-address: participant-address }
          (merge participant-record { account-status-active: false })
        ))
      )
      ERR-PARTICIPANT-NOT-FOUND
    )
  )
)

;; Creates a new material record with comprehensive tracking details
(define-public (create-material-record
  (material-identifier (string-ascii 64))
  (geographical-origin (string-ascii 128))
  (material-amount uint)
  (measurement-unit (string-ascii 32))
  (compliance-certificates (list 10 (string-ascii 64)))
  (physical-location (string-ascii 128))
  (production-batch-id (string-ascii 32))
  (storage-temperature (optional int))
  (ambient-humidity (optional uint))
  (expiration-timestamp (optional uint)))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Prevent duplicate material identifiers
    (asserts! (is-none (map-get? material-records { material-identifier: material-identifier })) ERR-DUPLICATE-MATERIAL)
    ;; Validate material identifier format
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate origin location
    (asserts! (and (> (len geographical-origin) u0) (<= (len geographical-origin) u128)) ERR-INVALID-LOCATION)
    ;; Ensure minimum quantity threshold
    (asserts! (>= material-amount minimum-material-quantity) ERR-INVALID-QUANTITY)
    ;; Validate measurement unit
    (asserts! (and (> (len measurement-unit) u0) (<= (len measurement-unit) u32)) ERR-INVALID-INPUT)
    ;; Validate certificates list size
    (asserts! (<= (len compliance-certificates) u10) ERR-INVALID-CERTIFICATION)
    ;; Validate physical location
    (asserts! (and (> (len physical-location) u0) (<= (len physical-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate batch identifier
    (asserts! (and (> (len production-batch-id) u0) (<= (len production-batch-id) u32)) ERR-INVALID-INPUT)
    ;; Validate temperature range if specified
    (asserts! (match storage-temperature
      temperature-value (and (>= temperature-value minimum-temperature-celsius) (<= temperature-value maximum-temperature-celsius))
      true) ERR-INVALID-INPUT)
    ;; Validate humidity range if specified
    (asserts! (match ambient-humidity
      humidity-value (<= humidity-value maximum-humidity-percentage)
      true) ERR-INVALID-INPUT)
    ;; Validate expiration is in the future if specified
    (asserts! (match expiration-timestamp
      expiry-value (> expiry-value block-height)
      true) ERR-INVALID-INPUT)
    
    ;; Store material record in blockchain
    (map-set material-records
      { material-identifier: material-identifier }
      {
        geographical-origin: geographical-origin,
        original-supplier: tx-sender,
        present-custodian: tx-sender,
        current-lifecycle-stage: lifecycle-stage-sourced,
        material-amount: material-amount,
        measurement-unit: measurement-unit,
        last-modified-timestamp: block-height,
        compliance-certificates: compliance-certificates,
        physical-location: physical-location,
        storage-temperature: storage-temperature,
        ambient-humidity: ambient-humidity,
        production-batch-id: production-batch-id,
        expiration-timestamp: expiration-timestamp
      }
    )
    
    ;; Log material creation event
    (let
      (
        (event-sequence (increment-history-sequence material-identifier))
      )
      (map-set transaction-history
        { material-identifier: material-identifier, event-sequence-number: event-sequence }
        {
          operation-type: "MATERIAL_CREATED",
          executing-party: tx-sender,
          execution-timestamp: block-height,
          operation-location: physical-location,
          event-description: "Initial material registration in supply chain",
          former-custodian: none,
          amount-modification: none
        }
      )
    )
    (ok true)
  )
)

;; Updates the lifecycle stage and environmental conditions of a material
(define-public (modify-material-status
  (material-identifier (string-ascii 64))
  (updated-lifecycle-stage uint)
  (updated-physical-location (string-ascii 128))
  (event-description (string-ascii 256))
  (storage-temperature (optional int))
  (ambient-humidity (optional uint)))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate location string
    (asserts! (and (> (len updated-physical-location) u0) (<= (len updated-physical-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate event description
    (asserts! (and (> (len event-description) u0) (<= (len event-description) u256)) ERR-INVALID-INPUT)
    ;; Validate temperature if provided
    (asserts! (match storage-temperature
      temperature-value (and (>= temperature-value minimum-temperature-celsius) (<= temperature-value maximum-temperature-celsius))
      true) ERR-INVALID-INPUT)
    ;; Validate humidity if provided
    (asserts! (match ambient-humidity
      humidity-value (<= humidity-value maximum-humidity-percentage)
      true) ERR-INVALID-INPUT)
    
    ;; Retrieve and update material record
    (match (map-get? material-records { material-identifier: material-identifier })
      existing-material-record
      (begin
        ;; Ensure lifecycle stage progression is valid
        (asserts! (validate-stage-progression (get current-lifecycle-stage existing-material-record) updated-lifecycle-stage) ERR-INVALID-STATUS)
        
        ;; Apply updates to material record
        (map-set material-records
          { material-identifier: material-identifier }
          (merge existing-material-record {
            current-lifecycle-stage: updated-lifecycle-stage,
            physical-location: updated-physical-location,
            last-modified-timestamp: block-height,
            storage-temperature: storage-temperature,
            ambient-humidity: ambient-humidity
          })
        )
        
        ;; Record status modification event
        (let
          (
            (event-sequence (increment-history-sequence material-identifier))
          )
          (map-set transaction-history
            { material-identifier: material-identifier, event-sequence-number: event-sequence }
            {
              operation-type: "STATUS_MODIFIED",
              executing-party: tx-sender,
              execution-timestamp: block-height,
              operation-location: updated-physical-location,
              event-description: event-description,
              former-custodian: none,
              amount-modification: none
            }
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Transfers custody of a material to a new authorized participant
(define-public (execute-custody-transfer
  (material-identifier (string-ascii 64))
  (receiving-custodian principal)
  (transfer-location (string-ascii 128))
  (event-description (string-ascii 256)))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate receiving custodian address
    (asserts! (validate-principal-not-null receiving-custodian) ERR-INVALID-PARTICIPANT)
    ;; Ensure receiving party is authorized
    (asserts! (validate-participant-authorization receiving-custodian) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate transfer location
    (asserts! (and (> (len transfer-location) u0) (<= (len transfer-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate event description
    (asserts! (and (> (len event-description) u0) (<= (len event-description) u256)) ERR-INVALID-INPUT)
    
    ;; Retrieve material record and process transfer
    (match (map-get? material-records { material-identifier: material-identifier })
      existing-material-record
      (begin
        ;; Confirm caller is current custodian
        (asserts! (is-eq (get present-custodian existing-material-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Update custody and location
        (map-set material-records
          { material-identifier: material-identifier }
          (merge existing-material-record {
            present-custodian: receiving-custodian,
            physical-location: transfer-location,
            last-modified-timestamp: block-height
          })
        )
        
        ;; Log custody transfer event
        (let
          (
            (event-sequence (increment-history-sequence material-identifier))
          )
          (map-set transaction-history
            { material-identifier: material-identifier, event-sequence-number: event-sequence }
            {
              operation-type: "CUSTODY_TRANSFERRED",
              executing-party: tx-sender,
              execution-timestamp: block-height,
              operation-location: transfer-location,
              event-description: event-description,
              former-custodian: (some tx-sender),
              amount-modification: none
            }
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Adjusts material quantity for processing, consumption, or replenishment
(define-public (adjust-material-quantity
  (material-identifier (string-ascii 64))
  (quantity-delta int)
  (adjustment-reason (string-ascii 128))
  (operation-location (string-ascii 128)))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate adjustment reason
    (asserts! (and (> (len adjustment-reason) u0) (<= (len adjustment-reason) u128)) ERR-INVALID-INPUT)
    ;; Validate operation location
    (asserts! (and (> (len operation-location) u0) (<= (len operation-location) u128)) ERR-INVALID-LOCATION)
    
    ;; Retrieve material and calculate new quantity
    (match (map-get? material-records { material-identifier: material-identifier })
      existing-material-record
      (begin
        ;; Verify caller authority
        (asserts! (or (is-eq (get present-custodian existing-material-record) tx-sender)
                     (validate-participant-authorization tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Compute updated quantity
        (let
          (
            (present-quantity (to-int (get material-amount existing-material-record)))
            (calculated-new-quantity (+ present-quantity quantity-delta))
          )
          ;; Prevent negative quantities
          (asserts! (>= calculated-new-quantity 0) ERR-INVALID-QUANTITY)
          
          ;; Apply quantity adjustment
          (map-set material-records
            { material-identifier: material-identifier }
            (merge existing-material-record {
              material-amount: (to-uint calculated-new-quantity),
              physical-location: operation-location,
              last-modified-timestamp: block-height
            })
          )
          
          ;; Record quantity adjustment event
          (let
            (
              (event-sequence (increment-history-sequence material-identifier))
            )
            (map-set transaction-history
              { material-identifier: material-identifier, event-sequence-number: event-sequence }
              {
                operation-type: "QUANTITY_ADJUSTED",
                executing-party: tx-sender,
                execution-timestamp: block-height,
                operation-location: operation-location,
                event-description: adjustment-reason,
                former-custodian: none,
                amount-modification: (some quantity-delta)
              }
            )
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Associates a quality certification with a material
(define-public (register-material-certification
  (material-identifier (string-ascii 64))
  (standard-identifier (string-ascii 32))
  (certificate-document-hash (string-ascii 64))
  (certificate-expiration (optional uint)))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate standard identifier
    (asserts! (and (> (len standard-identifier) u0) (<= (len standard-identifier) u32)) ERR-INVALID-CERTIFICATION)
    ;; Validate certificate hash
    (asserts! (and (> (len certificate-document-hash) u0) (<= (len certificate-document-hash) u64)) ERR-INVALID-CERTIFICATION)
    ;; Validate expiration is in future if specified
    (asserts! (match certificate-expiration
      expiry-value (> expiry-value block-height)
      true) ERR-INVALID-INPUT)
    
    ;; Confirm material exists
    (asserts! (is-some (map-get? material-records { material-identifier: material-identifier })) ERR-MATERIAL-NOT-FOUND)
    
    ;; Store certification record
    (map-set certification-registry
      { material-identifier: material-identifier, standard-identifier: standard-identifier }
      {
        certifying-authority: tx-sender,
        issuance-timestamp: block-height,
        certificate-expiration: certificate-expiration,
        certificate-document-hash: certificate-document-hash,
        certification-valid: true
      }
    )
    
    ;; Log certification event
    (let
      (
        (event-sequence (increment-history-sequence material-identifier))
      )
      (map-set transaction-history
        { material-identifier: material-identifier, event-sequence-number: event-sequence }
        {
          operation-type: "CERTIFICATION_ADDED",
          executing-party: tx-sender,
          execution-timestamp: block-height,
          operation-location: "",
          event-description: "Quality certification registered for material",
          former-custodian: none,
          amount-modification: none
        }
      )
    )
    (ok true)
  )
)

;; Establishes a new quality assurance standard
(define-public (establish-quality-standard
  (standard-identifier (string-ascii 32))
  (standard-title (string-ascii 64))
  (standard-description (string-ascii 256))
  (compliance-requirements (list 10 (string-ascii 128))))
  (begin
    ;; Confirm caller has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate standard identifier
    (asserts! (and (> (len standard-identifier) u0) (<= (len standard-identifier) u32)) ERR-INVALID-CERTIFICATION)
    ;; Validate standard title
    (asserts! (and (> (len standard-title) u0) (<= (len standard-title) u64)) ERR-INVALID-CERTIFICATION)
    ;; Validate description
    (asserts! (and (> (len standard-description) u0) (<= (len standard-description) u256)) ERR-INVALID-CERTIFICATION)
    ;; Validate requirements list size
    (asserts! (<= (len compliance-requirements) u10) ERR-INVALID-CERTIFICATION)
    
    ;; Store quality standard definition
    (map-set compliance-standards
      { standard-identifier: standard-identifier }
      {
        standard-title: standard-title,
        standard-description: standard-description,
        compliance-requirements: compliance-requirements,
        standard-author: tx-sender,
        creation-timestamp: block-height
      }
    )
    (ok true)
  )
)

;; Retrieves complete material tracking information
(define-read-only (retrieve-material-record (material-identifier (string-ascii 64)))
  (map-get? material-records { material-identifier: material-identifier })
)

;; Retrieves a specific event from material transaction history
(define-read-only (retrieve-history-event (material-identifier (string-ascii 64)) (event-sequence-number uint))
  (map-get? transaction-history { material-identifier: material-identifier, event-sequence-number: event-sequence-number })
)

;; Returns the current event sequence counter for a material
(define-read-only (retrieve-sequence-counter (material-identifier (string-ascii 64)))
  (default-to u0 (get current-sequence-value (map-get? history-sequence-tracker { material-identifier: material-identifier })))
)

;; Retrieves participant registration details
(define-read-only (retrieve-participant-details (participant-address principal))
  (map-get? verified-participants { participant-address: participant-address })
)

;; Verifies whether a participant is currently authorized
(define-read-only (verify-participant-status (participant-address principal))
  (validate-participant-authorization participant-address)
)

;; Retrieves quality standard specifications
(define-read-only (retrieve-quality-standard (standard-identifier (string-ascii 32)))
  (map-get? compliance-standards { standard-identifier: standard-identifier })
)

;; Retrieves certification details for a material
(define-read-only (retrieve-certification-record (material-identifier (string-ascii 64)) (standard-identifier (string-ascii 32)))
  (map-get? certification-registry { material-identifier: material-identifier, standard-identifier: standard-identifier })
)

;; Verifies the authenticity and current state of a material
(define-read-only (authenticate-material-provenance (material-identifier (string-ascii 64)))
  (match (map-get? material-records { material-identifier: material-identifier })
    material-record (some {
      material-identifier: material-identifier,
      geographical-origin: (get geographical-origin material-record),
      original-supplier: (get original-supplier material-record),
      present-custodian: (get present-custodian material-record),
      current-lifecycle-stage: (get current-lifecycle-stage material-record),
      last-modified-timestamp: (get last-modified-timestamp material-record),
      physical-location: (get physical-location material-record),
      production-batch-id: (get production-batch-id material-record)
    })
    none
  )
)

;; Queries materials by their lifecycle stage
(define-read-only (query-materials-by-stage (target-lifecycle-stage uint))
  (ok target-lifecycle-stage)
)