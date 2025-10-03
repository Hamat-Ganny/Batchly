# Batchly - Pharmaceutical Batch Tracking Smart Contract

A comprehensive blockchain-based solution for tracking pharmaceutical batches through their entire lifecycle, from manufacturing to dispensing, with complete custody chain monitoring and quality control.

## Overview

Batchly is a Clarity smart contract designed for the Stacks blockchain that provides transparent, immutable tracking of pharmaceutical batches. It ensures accountability, traceability, and compliance throughout the pharmaceutical supply chain by recording every transaction and custody transfer on the blockchain.

## Features

- **Batch Manufacturing**: Create new pharmaceutical batches with complete metadata
- **Phase Management**: Track batches through defined lifecycle phases
- **Custody Chain**: Immutable record of all handlers and transfers
- **Quality Control**: Monitor quality checks and facility transfers
- **Recall Management**: Execute and document product recalls
- **Audit Trail**: Complete historical record of all batch activities

## Batch Lifecycle Phases

The contract defines five distinct phases for pharmaceutical batches:

| Phase | Value | Description |
|-------|-------|-------------|
| `phase-manufactured` | 0 | Initial manufacturing completed |
| `phase-quality-checked` | 1 | Quality assurance tests passed |
| `phase-in-distribution` | 2 | In transit or warehoused |
| `phase-dispensed` | 3 | Delivered to final destination |
| `phase-recalled` | 4 | Product recall initiated |

## Data Structures

### Batch Record

Each batch contains the following information:

```clarity
{
  custodian: principal,           // Current custody holder
  producer: principal,            // Original manufacturer
  current-facility: string,       // Current location
  target-facility: string,        // Intended destination
  phase: uint,                    // Current lifecycle phase
  manufactured-at: uint,          // Manufacturing timestamp
  last-checked: uint,             // Last activity timestamp
  medication-name: string,        // Product name
  quantity: uint,                 // Quantity in batch
  expiry-value: uint             // Expiration date
}
```

### Custody Chain Record

Each custody checkpoint records:

```clarity
{
  activity: string,               // Type of activity
  handler: principal,             // Person responsible
  timestamp: uint,                // Block height
  facility: string,               // Location
  remarks: string                 // Additional notes
}
```

## Public Functions

### `manufacture-batch`

Creates a new pharmaceutical batch and assigns it a unique ID.

**Parameters:**
- `medication-name` (string-ascii 200): Name of the medication
- `target-facility` (string-ascii 100): Intended destination
- `current-facility` (string-ascii 100): Manufacturing facility
- `quantity` (uint): Batch quantity
- `expiry-value` (uint): Expiration date/block

**Returns:** `(response uint uint)` - Batch ID on success

**Example:**
```clarity
(contract-call? .meditrack manufacture-batch 
  "Aspirin 500mg" 
  "City Hospital Pharmacy" 
  "PharmaCorp Manufacturing Plant A"
  u10000
  u1000000)
```

### `update-batch-phase`

Updates the lifecycle phase of a batch. Only the current custodian can update.

**Parameters:**
- `batch-id` (uint): Batch identifier
- `new-phase` (uint): New phase value (0-4)
- `new-facility` (string-ascii 100): New facility location
- `remarks` (string-ascii 200): Update notes

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .meditrack update-batch-phase 
  u1 
  u1 
  "Quality Control Lab" 
  "Passed all quality checks")
```

### `transfer-batch`

Transfers custody of a batch to a new custodian.

**Parameters:**
- `batch-id` (uint): Batch identifier
- `new-custodian` (principal): New custody holder address

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .meditrack transfer-batch 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### `recall-batch`

Marks a batch as recalled and updates its status.

**Parameters:**
- `batch-id` (uint): Batch identifier
- `recall-remarks` (string-ascii 200): Reason for recall

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .meditrack recall-batch 
  u1 
  "Contamination detected in manufacturing line")
```

## Read-Only Functions

### `get-batch`

Retrieves complete batch information.

**Parameters:**
- `batch-id` (uint): Batch identifier

**Returns:** Batch record or none

### `get-custody-record`

Retrieves a specific custody chain entry.

**Parameters:**
- `batch-id` (uint): Batch identifier
- `checkpoint` (uint): Checkpoint index

**Returns:** Custody record or none

### `get-total-batches`

Returns the total number of batches created.

**Returns:** `uint`

### `get-next-batch-id`

Returns the next batch ID to be assigned.

**Returns:** `uint`

### `is-valid-phase`

Validates if a phase value is correct.

**Parameters:**
- `phase` (uint): Phase to validate

**Returns:** `bool`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation restricted to contract owner |
| u101 | `err-not-found` | Batch or record not found |
| u102 | `err-unauthorized` | Caller not authorized for operation |
| u103 | `err-invalid-phase` | Invalid phase value provided |
| u104 | `err-already-exists` | Batch already exists |

## Usage Workflow

### Standard Batch Flow

1. **Manufacturing**
   ```clarity
   (manufacture-batch "Medicine Name" "Destination" "Factory" quantity expiry)
   ```

2. **Quality Check**
   ```clarity
   (update-batch-phase batch-id u1 "QC Lab" "Quality approved")
   ```

3. **Distribution**
   ```clarity
   (update-batch-phase batch-id u2 "Warehouse" "In distribution")
   (transfer-batch batch-id distributor-address)
   ```

4. **Dispensing**
   ```clarity
   (update-batch-phase batch-id u3 "Pharmacy" "Ready for dispensing")
   ```

### Recall Scenario

```clarity
(recall-batch batch-id "Reason for recall")
```

## Security Considerations

- **Authorization**: Only the current custodian can update or transfer a batch
- **Immutability**: All custody chain records are permanent and cannot be deleted
- **Validation**: Input validation ensures data integrity
- **Transparency**: All transactions are publicly auditable on the blockchain

## Best Practices

1. **Always verify batch existence** before operations
2. **Check custodian status** before attempting transfers
3. **Document all actions** with clear remarks
4. **Monitor expiry values** to prevent expired product distribution
5. **Maintain custody chain integrity** by recording all transfers

## Integration Example

```clarity
;; Manufacturing facility creates batch
(contract-call? .meditrack manufacture-batch 
  "Antibiotic XYZ 250mg" 
  "Regional Hospital" 
  "Manufacturing Plant 1"
  u50000
  u2000000)

;; Quality control approves
(contract-call? .meditrack update-batch-phase 
  u1 
  u1 
  "QC Facility" 
  "Batch passed sterility tests")

;; Transfer to distributor
(contract-call? .meditrack transfer-batch 
  u1 
  'ST1DISTRIBUTOR...)

;; Distributor ships
(contract-call? .meditrack update-batch-phase 
  u1 
  u2 
  "Distribution Center" 
  "Shipped to hospital")
```

## Limitations

- **Checkpoint tracking**: The current implementation of `get-custody-checkpoint` always returns `u1`, limiting full custody chain enumeration
- **Storage**: No automatic cleanup of expired batches
- **Search**: No built-in search functionality for batches by medication name or facility

## Future Enhancements

- Implement proper checkpoint counter for complete custody chain tracking
- Add batch search and filtering capabilities
- Include temperature and condition monitoring
- Integrate with IoT sensors for real-time tracking
- Add role-based access control for different supply chain participants
- Implement batch splitting and merging functionality