(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_ACHIEVEMENT_EXISTS (err u201))
(define-constant ERR_INVALID_ACHIEVEMENT_TYPE (err u202))
(define-constant ERR_INVALID_SCORE (err u203))
(define-constant ERR_ACHIEVEMENT_NOT_FOUND (err u204))

(define-data-var admin principal tx-sender)
(define-data-var next-achievement-id uint u1)

(define-map achievements
  { achievement-id: uint }
  {
    student-id: uint,
    achievement-type: (string-ascii 30),
    title: (string-ascii 100),
    description: (string-ascii 200),
    score: uint,
    max-score: uint,
    issuer: principal,
    issued-block: uint,
    expiry-block: (optional uint),
    verified: bool
  }
)

(define-map student-achievements
  { student-id: uint, achievement-type: (string-ascii 30) }
  { achievement-ids: (list 50 uint), total-count: uint }
)

(define-map achievement-types
  { type-name: (string-ascii 30) }
  { description: (string-ascii 100), active: bool }
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievements { achievement-id: achievement-id })
)

(define-read-only (get-student-achievements (student-id uint) (achievement-type (string-ascii 30)))
  (map-get? student-achievements { student-id: student-id, achievement-type: achievement-type })
)

(define-read-only (is-valid-achievement-type (achievement-type (string-ascii 30)))
  (match (map-get? achievement-types { type-name: achievement-type })
    type-data (get active type-data)
    false
  )
)

(define-read-only (is-achievement-valid (achievement-id uint))
  (match (get-achievement achievement-id)
    achievement-data 
      (match (get expiry-block achievement-data)
        expiry (< stacks-block-height expiry)
        true)
    false
  )
)

(define-read-only (calculate-achievement-percentage (achievement-id uint))
  (match (get-achievement achievement-id)
    achievement-data
      (let ((score (get score achievement-data)) (max-score (get max-score achievement-data)))
        (if (> max-score u0) (ok (/ (* score u100) max-score)) (ok u0)))
    (ok u0)
  )
)

(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
    (var-set admin new-admin)
    (ok true)
  )
)

(define-public (register-achievement-type (type-name (string-ascii 30)) (description (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
    (map-set achievement-types
      { type-name: type-name }
      { description: description, active: true }
    )
    (ok true)
  )
)

(define-public (issue-achievement 
  (student-id uint)
  (achievement-type (string-ascii 30))
  (title (string-ascii 100))
  (description (string-ascii 200))
  (score uint)
  (max-score uint)
  (expiry-blocks (optional uint))
)
  (let ((current-id (var-get next-achievement-id)) (current-block stacks-block-height))
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (is-valid-achievement-type achievement-type) ERR_INVALID_ACHIEVEMENT_TYPE)
      (asserts! (<= score max-score) ERR_INVALID_SCORE)
      
      (map-set achievements
        { achievement-id: current-id }
        {
          student-id: student-id,
          achievement-type: achievement-type,
          title: title,
          description: description,
          score: score,
          max-score: max-score,
          issuer: tx-sender,
          issued-block: current-block,
          expiry-block: (match expiry-blocks blocks (some (+ current-block blocks)) none),
          verified: true
        }
      )
      
      (let ((current-achievements (default-to 
                                   { achievement-ids: (list), total-count: u0 }
                                   (get-student-achievements student-id achievement-type))))
        (map-set student-achievements
          { student-id: student-id, achievement-type: achievement-type }
          {
            achievement-ids: (unwrap-panic (as-max-len? (append (get achievement-ids current-achievements) current-id) u50)),
            total-count: (+ (get total-count current-achievements) u1)
          }
        )
      )
      
      (var-set next-achievement-id (+ current-id u1))
      (ok current-id)
    )
  )
)
