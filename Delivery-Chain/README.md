# Supply Chain Transparency Protocol

## Overview

The Supply Chain Transparency Protocol is a comprehensive blockchain-based smart contract system designed to track raw materials from their origin through final delivery. Built on the Stacks blockchain using Clarity, this contract ensures authenticity, quality compliance, and complete transparency across all supply chain participants.

## Core Features

### Material Tracking
- Complete lifecycle monitoring from sourcing to delivery
- Real-time location and custody tracking
- Environmental condition monitoring (temperature and humidity)
- Batch identification and expiration date management
- Quantity adjustment tracking for processing and consumption

### Participant Management
- Authorized participant registration and verification
- Role-based access control
- Certification tracking for participants
- Account activation and deactivation capabilities

### Quality Assurance
- Material certification registration
- Quality standard establishment and management
- Compliance certificate tracking
- Multi-standard support per material

### Audit Trail
- Immutable transaction history for all material events
- Detailed event logging with timestamps and locations
- Sequential event numbering for chronological tracking
- Operation type classification for easy filtering

## Lifecycle Stages

Materials progress through six defined lifecycle stages:

1. Sourced (Stage 1) - Initial material acquisition
2. In Transit (Stage 2) - Material transportation
3. Processed (Stage 3) - Initial processing operations
4. Manufactured (Stage 4) - Manufacturing operations
5. Distributed (Stage 5) - Distribution network
6. Delivered (Stage 6) - Final delivery to end recipient

## Key Functions

### Administrative Functions

#### register-authorized-participant
Registers a new authorized participant in the supply chain network.

**Parameters:**
- participant-address: Principal address of the participant
- organization-name: Name of the organization (max 64 characters)
- participant-role: Role in supply chain (max 32 characters)
- primary-facility-location: Main facility location (max 128 characters)
- held-certifications: List of up to 5 certification identifiers

**Access:** Contract deployer only

#### revoke-participant-authorization
Deactivates an existing participant's authorization.

**Parameters:**
- participant-address: Principal address to revoke

**Access:** Contract deployer only

### Material Management Functions

#### create-material-record
Creates a new material tracking record with comprehensive details.

**Parameters:**
- material-identifier: Unique identifier (max 64 characters)
- geographical-origin: Origin location (max 128 characters)
- material-amount: Quantity of material (minimum 1)
- measurement-unit: Unit of measurement (max 32 characters)
- compliance-certificates: List of up to 10 certificate identifiers
- physical-location: Current location (max 128 characters)
- production-batch-id: Batch identifier (max 32 characters)
- storage-temperature: Optional temperature in Celsius (-1000 to 1000)
- ambient-humidity: Optional humidity percentage (0-100)
- expiration-timestamp: Optional expiration block height

**Access:** Authorized participants only

#### modify-material-status
Updates the lifecycle stage and environmental conditions of a material.

**Parameters:**
- material-identifier: Material to update
- updated-lifecycle-stage: New lifecycle stage (must progress forward)
- updated-physical-location: New location
- event-description: Description of the status change (max 256 characters)
- storage-temperature: Optional updated temperature
- ambient-humidity: Optional updated humidity

**Access:** Authorized participants only

#### execute-custody-transfer
Transfers custody of a material to another authorized participant.

**Parameters:**
- material-identifier: Material to transfer
- receiving-custodian: Principal address of new custodian
- transfer-location: Location of transfer
- event-description: Transfer details (max 256 characters)

**Access:** Current custodian only

#### adjust-material-quantity
Adjusts material quantity for processing, consumption, or replenishment.

**Parameters:**
- material-identifier: Material to adjust
- quantity-delta: Change in quantity (can be positive or negative)
- adjustment-reason: Reason for adjustment (max 128 characters)
- operation-location: Location of adjustment

**Access:** Current custodian or authorized participants

### Quality Management Functions

#### register-material-certification
Associates a quality certification with a specific material.

**Parameters:**
- material-identifier: Material being certified
- standard-identifier: Quality standard identifier (max 32 characters)
- certificate-document-hash: Hash of certificate document (max 64 characters)
- certificate-expiration: Optional expiration block height

**Access:** Authorized participants only

#### establish-quality-standard
Creates a new quality assurance standard.

**Parameters:**
- standard-identifier: Unique standard ID (max 32 characters)
- standard-title: Standard name (max 64 characters)
- standard-description: Detailed description (max 256 characters)
- compliance-requirements: List of up to 10 requirement descriptions

**Access:** Authorized participants only

### Read-Only Functions

#### retrieve-material-record
Returns complete material tracking information for a given identifier.

#### retrieve-history-event
Returns a specific event from a material's transaction history.

#### retrieve-sequence-counter
Returns the current event sequence counter for a material.

#### retrieve-participant-details
Returns registration details for a participant.

#### verify-participant-status
Checks if a participant is currently authorized.

#### retrieve-quality-standard
Returns specifications for a quality standard.

#### retrieve-certification-record
Returns certification details for a material and standard combination.

#### authenticate-material-provenance
Verifies authenticity and returns key provenance data for a material.

#### query-materials-by-stage
Helper function for querying materials at a specific lifecycle stage.

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (100): Caller lacks required permissions
- ERR-MATERIAL-NOT-FOUND (101): Material identifier not found
- ERR-INVALID-STATUS (102): Invalid lifecycle stage transition
- ERR-INVALID-PARTICIPANT (103): Invalid participant address or data
- ERR-DUPLICATE-MATERIAL (104): Material identifier already exists
- ERR-INVALID-LOCATION (105): Location string invalid
- ERR-INVALID-TIMESTAMP (106): Timestamp validation failed
- ERR-INVALID-QUANTITY (107): Quantity below minimum or negative
- ERR-PARTICIPANT-NOT-FOUND (108): Participant not registered
- ERR-INVALID-CERTIFICATION (109): Certification data invalid
- ERR-MATERIAL-ALREADY-PROCESSED (110): Material in invalid state for operation
- ERR-INVALID-INPUT (111): General input validation failure

## Data Structures

### Material Records
Complete tracking information including origin, custody, lifecycle stage, quantity, environmental conditions, certifications, and expiration data.

### Transaction History
Immutable audit trail with operation type, executor, timestamp, location, description, and quantity changes.

### Verified Participants
Registry of authorized supply chain participants with organization details, roles, certifications, and account status.

### Compliance Standards
Quality assurance standards with requirements, descriptions, and authorship information.

### Certification Registry
Material-specific certifications linking materials to quality standards with validity tracking.

## Security Features

- Role-based access control for all write operations
- Contract deployer-only administrative functions
- Custody verification for transfers and modifications
- Principal validation to prevent zero-address operations
- Lifecycle stage progression validation
- Input validation for all parameters
- Immutable audit trail for accountability

## Usage Example

1. Contract deployer registers authorized participants
2. Supplier creates material record at sourcing stage
3. Material progresses through lifecycle stages with status updates
4. Custody transfers occur between authorized participants
5. Quality certifications are registered as materials meet standards
6. Quantity adjustments track processing and consumption
7. Complete history remains accessible for audit and verification

## Technical Specifications

- Language: Clarity
- Blockchain: Stacks
- Maximum string lengths: 256 characters (varies by field)
- Temperature range: -1000 to 1000 Celsius
- Humidity range: 0-100 percent
- Maximum certifications per material: 10
- Maximum certifications per participant: 5
- Maximum requirements per standard: 10