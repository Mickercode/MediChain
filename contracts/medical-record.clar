;; medical-record.clar
;; Defines a decentralized medical record system for patient data.

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u102))
(define-constant ERR-INVALID-DATA (err u103))
(define-constant ERR-RECORD-EXISTS (err u104))

;; Data maps
(define-map patient-records
    { patient-id: principal, record-id: uint }
    { record-uri: (string-ascii 64), timestamp: uint, access-list: (list 20 principal) }
)

(define-map patient-permissions
    { patient-id: principal, authorized-party: principal }
    { can-write: bool, can-read: bool }
)

(define-map patient-record-counter
    { patient-id: principal }
    { counter: uint }
)

;; Helper functions
(define-read-only (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (has-read-permission (patient-id principal) (record (optional {record-uri: (string-ascii 64), timestamp: uint, access-list: (list 20 principal)})))
    (match record
        some-record
        (let ((access-list (get access-list some-record))
              (permissions (map-get? patient-permissions { patient-id: patient-id, authorized-party: tx-sender })))
            (or 
                (is-eq patient-id tx-sender)
                (is-contract-owner)
                (is-some (index-of access-list tx-sender))
                (match permissions
                    some-perms (get can-read some-perms)
                    false
                )
            )
        )
        false
    )
)

(define-private (has-write-permission (patient-id principal))
    (let ((permissions (map-get? patient-permissions { patient-id: patient-id, authorized-party: tx-sender })))
        (or 
            (is-eq patient-id tx-sender)
            (is-contract-owner)
            (match permissions
                some-perms (get can-write some-perms)
                false
            )
        )
    )
)

(define-private (get-next-record-id (patient-id principal))
    (let ((counter-data (map-get? patient-record-counter { patient-id: patient-id })))
        (match counter-data
            some-counter (+ (get counter some-counter) u1)
            u1
        )
    )
)

;; Public functions

;; Creates a new patient record
(define-public (create-record (patient-id principal) (record-uri (string-ascii 64)) (access-list (list 20 principal)))
    (let ((record-id (get-next-record-id patient-id))
          (record-key { patient-id: patient-id, record-id: record-id })
          (validated-uri (if (> (len record-uri) u0) record-uri ""))
          (validated-access-list (if (> (len access-list) u0) access-list (list))))
        (begin
            (asserts! (has-write-permission patient-id) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (> (len validated-uri) u0) ERR-INVALID-DATA)
            (asserts! (is-none (map-get? patient-records record-key)) ERR-RECORD-EXISTS)

            (map-set patient-record-counter 
                { patient-id: patient-id } 
                { counter: record-id }
            )

            (map-set patient-records 
                record-key
                { record-uri: validated-uri, timestamp: block-height, access-list: validated-access-list }
            )

            (ok record-id)
        )
    )
)

;; Retrieves a patient record
(define-read-only (get-record (patient-id principal) (record-id uint))
    (let ((record-data (map-get? patient-records { patient-id: patient-id, record-id: record-id })))
        (if (has-read-permission patient-id record-data)
            (match record-data
                some-record (ok some-record)
                ERR-RECORD-NOT-FOUND
            )
            ERR-UNAUTHORIZED-ACCESS
        )
    )
)

;; Updates a patient record - restricted access
(define-public (update-record (patient-id principal) (record-id uint) (new-record-uri (string-ascii 64)))
    (let ((record-key { patient-id: patient-id, record-id: record-id })
          (existing-record (map-get? patient-records record-key))
          (validated-uri (if (> (len new-record-uri) u0) new-record-uri "")))
        (begin
            (asserts! (has-write-permission patient-id) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (> (len validated-uri) u0) ERR-INVALID-DATA)
            (asserts! (is-some existing-record) ERR-RECORD-NOT-FOUND)

            (match existing-record
                some-record
                (begin
                    (map-set patient-records 
                        record-key
                        (merge some-record { record-uri: validated-uri, timestamp: block-height })
                    )
                    (ok true)
                )
                ERR-RECORD-NOT-FOUND
            )
        )
    )
)

;; Grants read/write permissions to another principal
(define-public (grant-permissions (patient-id principal) (authorized-party principal) (can-read bool) (can-write bool))
    (let ((validated-read (if (is-eq can-read true) true false))
          (validated-write (if (is-eq can-write true) true false)))
        (begin
            (asserts! (is-eq patient-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (not (is-eq patient-id authorized-party)) ERR-INVALID-DATA)

            (map-set patient-permissions 
                { patient-id: patient-id, authorized-party: authorized-party }
                { can-write: validated-write, can-read: validated-read }
            )

            (ok true)
        )
    )
)

;; Revokes read/write permissions from a principal
(define-public (revoke-permissions (patient-id principal) (authorized-party principal))
    (begin
        (asserts! (is-eq patient-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq patient-id authorized-party)) ERR-INVALID-DATA)
        (asserts! (is-some (map-get? patient-permissions { patient-id: patient-id, authorized-party: authorized-party })) ERR-RECORD-NOT-FOUND)

        (map-delete patient-permissions { patient-id: patient-id, authorized-party: authorized-party })
        (ok true)
    )
)

;; Read-only function to check permissions
(define-read-only (check-permissions (patient-id principal) (authorized-party principal))
    (default-to 
        { can-write: false, can-read: false } 
        (map-get? patient-permissions { patient-id: patient-id, authorized-party: authorized-party })
    )
)

;; Get total number of records for a patient
(define-read-only (get-patient-record-count (patient-id principal))
    (let ((counter-data (map-get? patient-record-counter { patient-id: patient-id })))
        (match counter-data
            some-counter (get counter some-counter)
            u0
        )
    )
)