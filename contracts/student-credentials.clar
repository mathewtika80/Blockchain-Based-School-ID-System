(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_INVALID_CREDENTIAL_TYPE (err u301))
(define-constant ERR_CREDENTIAL_NOT_FOUND (err u302))
(define-constant ERR_CREDENTIAL_REVOKED (err u303))
(define-constant ERR_INVALID_STUDENT (err u304))

(define-data-var admin principal tx-sender)
(define-data-var next-credential-id uint u1)

(define-map credentials
  { credential-id: uint }
  {
    student-id: uint,
    credential-type: (string-ascii 30),
    credential-name: (string-ascii 100),
    grade: (string-ascii 10),
    credential-hash: (buff 32),
    issued-date: uint,
    issuer: principal,
    revoked: bool,
    revocation-reason: (optional (string-ascii 200))
  }
)

(define-map student-credentials-index
  { student-id: uint }
  { credential-ids: (list 100 uint), total-credentials: uint }
)

(define-map verification-codes
  { verification-code: (string-ascii 20) }
  { credential-id: uint }
)

(define-map credential-types
  { type-name: (string-ascii 30) }
  { description: (string-ascii 100), requires-grade: bool, active: bool }
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-student-credentials (student-id uint))
  (map-get? student-credentials-index { student-id: student-id })
)

(define-read-only (verify-credential (verification-code (string-ascii 20)))
  (match (map-get? verification-codes { verification-code: verification-code })
    code-data (get-credential (get credential-id code-data))
    none
  )
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (get-credential credential-id)
    credential-data (not (get revoked credential-data))
    false
  )
)

(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
    (var-set admin new-admin)
    (ok true)
  )
)

(define-public (register-credential-type (type-name (string-ascii 30)) (description (string-ascii 100)) (requires-grade bool))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
    (map-set credential-types
      { type-name: type-name }
      { description: description, requires-grade: requires-grade, active: true }
    )
    (ok true)
  )
)

(define-public (issue-credential
  (student-id uint)
  (credential-type (string-ascii 30))
  (credential-name (string-ascii 100))
  (grade (string-ascii 10))
  (credential-hash (buff 32))
  (verification-code (string-ascii 20))
)
  (let ((current-id (var-get next-credential-id)) (current-block stacks-block-height))
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (> student-id u0) ERR_INVALID_STUDENT)
      
      (map-set credentials
        { credential-id: current-id }
        {
          student-id: student-id,
          credential-type: credential-type,
          credential-name: credential-name,
          grade: grade,
          credential-hash: credential-hash,
          issued-date: current-block,
          issuer: tx-sender,
          revoked: false,
          revocation-reason: none
        }
      )
      
      (map-set verification-codes
        { verification-code: verification-code }
        { credential-id: current-id }
      )
      
      (let ((current-index (default-to 
                            { credential-ids: (list), total-credentials: u0 }
                            (get-student-credentials student-id))))
        (map-set student-credentials-index
          { student-id: student-id }
          {
            credential-ids: (unwrap-panic (as-max-len? (append (get credential-ids current-index) current-id) u100)),
            total-credentials: (+ (get total-credentials current-index) u1)
          }
        )
      )
      
      (var-set next-credential-id (+ current-id u1))
      (ok current-id)
    )
  )
)

(define-public (revoke-credential (credential-id uint) (reason (string-ascii 200)))
  (let ((credential-data (unwrap! (get-credential credential-id) ERR_CREDENTIAL_NOT_FOUND)))
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (not (get revoked credential-data)) ERR_CREDENTIAL_REVOKED)
      
      (map-set credentials
        { credential-id: credential-id }
        (merge credential-data { revoked: true, revocation-reason: (some reason) })
      )
      (ok true)
    )
  )
)