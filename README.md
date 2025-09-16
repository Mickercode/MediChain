
# Decentralized Medical Record System  
*A Clarity Smart Contract for Secure, Patient-Centric Healthcare Data Management*  

---

## 📖 Overview  
This contract defines a **decentralized medical record system** that enables patients to securely create, manage, and share their medical records on the blockchain. The design prioritizes **patient ownership**, **access control**, and **data integrity** while ensuring transparency for authorized parties.  

Core principles:  
- **Patients own their records** and control access rights.  
- **Fine-grained permissions** for read and write operations.  
- **Immutable audit trail** with timestamps tied to `block-height`.  
- **Decentralized identity** via blockchain principals (no central authority).  

---

## ⚙️ Features  
- **Record Creation & Management**  
  - Patients or authorized writers can create medical records linked to a `record-uri` (e.g., IPFS, Arweave, or secure off-chain storage).  
  - Records are immutable but can be **updated** with new versions.  

- **Access Control**  
  - Read and write permissions are controlled at the patient level.  
  - Patients can **grant** or **revoke** permissions for other principals.  
  - Access can also be granted through **record-specific access lists**.  

- **Security & Integrity**  
  - Unauthorized actions return predefined error codes.  
  - Permissions are strictly enforced before record operations.  
  - Records are time-stamped using the blockchain’s `block-height`.  

- **Auditability**  
  - Patients can track the **number of records** they own.  
  - Read-only functions provide transparency into permissions and records.  

---

## 🗂️ Data Structures  

### Maps  
#### `patient-records`  
Stores each patient’s records.  
```clarity
{ patient-id: principal, record-id: uint } 
{ record-uri: (string-ascii 64), timestamp: uint, access-list: (list 20 principal) }
````

#### `patient-permissions`

Defines read/write permissions for third parties.

```clarity
{ patient-id: principal, authorized-party: principal }
{ can-write: bool, can-read: bool }
```

#### `patient-record-counter`

Maintains a per-patient counter for record IDs.

```clarity
{ patient-id: principal }
{ counter: uint }
```

---

## 🚨 Error Codes

| Code   | Description                      |
| ------ | -------------------------------- |
| `u100` | Caller is not the contract owner |
| `u101` | Record not found                 |
| `u102` | Unauthorized access              |
| `u103` | Invalid data (e.g., empty URI)   |
| `u104` | Record already exists            |

---

## 📌 Public Functions

### Record Management

* **`(create-record patient-id record-uri access-list)`**
  Creates a new medical record for the patient.
  Returns: `ok(record-id)`

* **`(get-record patient-id record-id)`** *(read-only)*
  Retrieves a record if caller has read permissions.

* **`(update-record patient-id record-id new-record-uri)`**
  Updates an existing record’s URI.

* **`(get-patient-record-count patient-id)`** *(read-only)*
  Returns the total number of records for a patient.

---

### Permissions Management

* **`(grant-permissions patient-id authorized-party can-read can-write)`**
  Grants read/write access to another principal.

* **`(revoke-permissions patient-id authorized-party)`**
  Revokes an authorized party’s permissions.

* **`(check-permissions patient-id authorized-party)`** *(read-only)*
  Returns the current read/write permissions for a party.

---

## 🔒 Access Control Rules

| Action                   | Who Can Perform                               |
| ------------------------ | --------------------------------------------- |
| Create Record            | Patient or authorized writer                  |
| Update Record            | Patient or authorized writer                  |
| Read Record              | Patient, contract owner, or authorized reader |
| Grant/Revoke Permissions | Patient only                                  |
| View Permissions         | Anyone (read-only)                            |

---

## 🛠️ Deployment

### Requirements

* [Stacks Blockchain](https://docs.stacks.co/)
* Clarity Contract Deployer (e.g., [Clarinet](https://github.com/hirosystems/clarinet))

### Steps

1. Clone the repository.
2. Deploy using Clarinet:

   ```bash
   clarinet contract publish medical-record
   ```
3. Interact with the contract via Clarinet console or a frontend dApp.

---

## 🌐 Integration Example

A healthcare dApp could:

* Store encrypted medical files on IPFS.
* Save the file’s URI in `record-uri`.
* Allow only authorized doctors (principals) to retrieve and view the record.
* Enable patients to revoke access at any time.

---

## ✅ Future Improvements

* Add **role-based access control** (e.g., doctor, nurse, insurer).
* Implement **record version history** tracking.
* Integrate with **decentralized identity (DID)** solutions.
* Add **event logs** for better auditing.

---

## 📄 License

This contract is released under the **MIT License**.



---


