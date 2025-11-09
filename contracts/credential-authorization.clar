(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_INVALID_AUTHORIZATION (err u401))
(define-constant ERR_AUTHORIZATION_EXPIRED (err u402))
(define-constant ERR_AUTHORIZATION_REVOKED (err u403))
(define-constant ERR_DUPLICATE_AUTHORIZATION (err u404))
(define-constant ERR_INVALID_DURATION (err u405))

(define-data-var next-authorization-id uint u1)

(define-map authorizations
  { authorization-id: uint }
  {
    credential-id: uint,
    authorized-party: principal,
    granted-by: principal,
    granted-at: uint,
    expires-at: uint,
    purpose: (string-ascii 100),
    revoked: bool,
    access-count: uint,
    last-accessed: (optional uint)
  }
)

(define-map credential-authorizations
  { credential-id: uint }
  { authorization-ids: (list 50 uint), total-authorizations: uint }
)

(define-map party-authorizations
  { authorized-party: principal }
  { authorization-ids: (list 100 uint) }
)

(define-map access-logs
  { authorization-id: uint, access-index: uint }
  { accessed-at: uint, accessor: principal }
)

(define-read-only (get-authorization (authorization-id uint))
  (map-get? authorizations { authorization-id: authorization-id })
)

(define-read-only (get-credential-authorizations (credential-id uint))
  (map-get? credential-authorizations { credential-id: credential-id })
)

(define-read-only (get-party-authorizations (party principal))
  (map-get? party-authorizations { authorized-party: party })
)

(define-read-only (is-authorization-valid (authorization-id uint))
  (match (get-authorization authorization-id)
    auth-data
      (and
        (not (get revoked auth-data))
        (< stacks-block-height (get expires-at auth-data)))
    false
  )
)

(define-public (grant-authorization
  (credential-id uint)
  (authorized-party principal)
  (duration-blocks uint)
  (purpose (string-ascii 100))
)
  (let
    (
      (auth-id (var-get next-authorization-id))
      (current-block stacks-block-height)
      (expiry-block (+ current-block duration-blocks))
    )
    (begin
      (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
      
      (map-set authorizations
        { authorization-id: auth-id }
        {
          credential-id: credential-id,
          authorized-party: authorized-party,
          granted-by: tx-sender,
          granted-at: current-block,
          expires-at: expiry-block,
          purpose: purpose,
          revoked: false,
          access-count: u0,
          last-accessed: none
        }
      )
      
      (let ((cred-auths (default-to
                         { authorization-ids: (list), total-authorizations: u0 }
                         (get-credential-authorizations credential-id))))
        (map-set credential-authorizations
          { credential-id: credential-id }
          {
            authorization-ids: (unwrap-panic (as-max-len? (append (get authorization-ids cred-auths) auth-id) u50)),
            total-authorizations: (+ (get total-authorizations cred-auths) u1)
          }
        )
      )
      
      (let ((party-auths (default-to
                          { authorization-ids: (list) }
                          (get-party-authorizations authorized-party))))
        (map-set party-authorizations
          { authorized-party: authorized-party }
          { authorization-ids: (unwrap-panic (as-max-len? (append (get authorization-ids party-auths) auth-id) u100)) }
        )
      )
      
      (var-set next-authorization-id (+ auth-id u1))
      (ok auth-id)
    )
  )
)

(define-public (revoke-authorization (authorization-id uint))
  (let ((auth-data (unwrap! (get-authorization authorization-id) ERR_INVALID_AUTHORIZATION)))
    (begin
      (asserts! (is-eq tx-sender (get granted-by auth-data)) ERR_UNAUTHORIZED)
      (asserts! (not (get revoked auth-data)) ERR_AUTHORIZATION_REVOKED)
      
      (map-set authorizations
        { authorization-id: authorization-id }
        (merge auth-data { revoked: true })
      )
      (ok true)
    )
  )
)

(define-public (access-credential (authorization-id uint))
  (let
    (
      (auth-data (unwrap! (get-authorization authorization-id) ERR_INVALID_AUTHORIZATION))
      (current-block stacks-block-height)
      (access-index (get access-count auth-data))
    )
    (begin
      (asserts! (is-eq tx-sender (get authorized-party auth-data)) ERR_UNAUTHORIZED)
      (asserts! (not (get revoked auth-data)) ERR_AUTHORIZATION_REVOKED)
      (asserts! (< current-block (get expires-at auth-data)) ERR_AUTHORIZATION_EXPIRED)
      
      (map-set access-logs
        { authorization-id: authorization-id, access-index: access-index }
        { accessed-at: current-block, accessor: tx-sender }
      )
      
      (map-set authorizations
        { authorization-id: authorization-id }
        (merge auth-data
          {
            access-count: (+ access-index u1),
            last-accessed: (some current-block)
          }
        )
      )
      
      (ok (get credential-id auth-data))
    )
  )
)
