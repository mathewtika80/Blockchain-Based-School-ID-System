(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_STUDENT_NOT_FOUND (err u101))
(define-constant ERR_STUDENT_EXISTS (err u102))
(define-constant ERR_INVALID_AGE (err u103))
(define-constant ERR_INVALID_STATUS (err u104))

(define-constant ERR_ATTENDANCE_EXISTS (err u105))
(define-constant ERR_ATTENDANCE_NOT_FOUND (err u106))
(define-constant ERR_INVALID_DATE (err u107))

(define-data-var admin principal tx-sender)
(define-data-var next-student-id uint u1)

(define-map students
  { student-id: uint }
  {
    name: (string-ascii 50),
    course: (string-ascii 30),
    age: uint,
    status: (string-ascii 20),
    registration-block: uint,
    last-updated: uint
  }
)

(define-map student-lookup
  { principal: principal }
  { student-id: uint }
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-next-student-id)
  (var-get next-student-id)
)

(define-read-only (get-student (student-id uint))
  (map-get? students { student-id: student-id })
)

(define-read-only (get-student-by-principal (student-principal principal))
  (match (map-get? student-lookup { principal: student-principal })
    entry (get-student (get student-id entry))
    none
  )
)

(define-read-only (is-valid-status (status (string-ascii 20)))
  (or 
    (is-eq status "active")
    (or
      (is-eq status "inactive")
      (or
        (is-eq status "graduated")
        (or
          (is-eq status "suspended")
          (is-eq status "transferred")
        )
      )
    )
  )
)

(define-read-only (is-valid-age (age uint))
  (and (>= age u5) (<= age u100))
)

(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
    (var-set admin new-admin)
    (ok true)
  )
)

(define-public (register-student 
  (student-principal principal)
  (name (string-ascii 50))
  (course (string-ascii 30))
  (age uint)
)
  (let 
    (
      (current-id (var-get next-student-id))
      (current-block stacks-block-height)
    )
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (is-none (map-get? student-lookup { principal: student-principal })) ERR_STUDENT_EXISTS)
      (asserts! (is-valid-age age) ERR_INVALID_AGE)
      
      (map-set students
        { student-id: current-id }
        {
          name: name,
          course: course,
          age: age,
          status: "active",
          registration-block: current-block,
          last-updated: current-block
        }
      )
      
      (map-set student-lookup
        { principal: student-principal }
        { student-id: current-id }
      )
      
      (var-set next-student-id (+ current-id u1))
      (ok current-id)
    )
  )
)

(define-public (update-student-status (student-id uint) (new-status (string-ascii 20)))
  (let 
    (
      (student-data (unwrap! (map-get? students { student-id: student-id }) ERR_STUDENT_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
      
      (map-set students
        { student-id: student-id }
        (merge student-data { status: new-status, last-updated: current-block })
      )
      (ok true)
    )
  )
)

(define-public (update-student-course (student-id uint) (new-course (string-ascii 30)))
  (let 
    (
      (student-data (unwrap! (map-get? students { student-id: student-id }) ERR_STUDENT_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      
      (map-set students
        { student-id: student-id }
        (merge student-data { course: new-course, last-updated: current-block })
      )
      (ok true)
    )
  )
)

(define-public (graduate-student (student-id uint))
  (update-student-status student-id "graduated")
)

(define-public (suspend-student (student-id uint))
  (update-student-status student-id "suspended")
)

(define-public (reactivate-student (student-id uint))
  (update-student-status student-id "active")
)

(define-read-only (get-student-count)
  (- (var-get next-student-id) u1)
)

(define-read-only (get-contract-info)
  {
    admin: (var-get admin),
    total-students: (get-student-count),
    next-id: (var-get next-student-id),
    current-block: stacks-block-height
  }
)

(define-read-only (is-student-active (student-id uint))
  (match (get-student student-id)
    student-data (is-eq (get status student-data) "active")
    false
  )
)


(define-map attendance-records
  { student-id: uint, date: uint }
  { present: bool, recorded-block: uint, notes: (string-ascii 100) }
)

(define-map attendance-stats
  { student-id: uint }
  { total-days: uint, present-days: uint, last-updated: uint }
)

(define-read-only (get-attendance (student-id uint) (date uint))
  (map-get? attendance-records { student-id: student-id, date: date })
)

(define-read-only (get-attendance-stats (student-id uint))
  (map-get? attendance-stats { student-id: student-id })
)

(define-read-only (calculate-attendance-rate (student-id uint))
  (match (get-attendance-stats student-id)
    stats 
      (let ((total (get total-days stats)) (present (get present-days stats)))
        (if (> total u0)
          (ok (/ (* present u100) total))
          (ok u0)))
    (ok u0)))

(define-read-only (is-student-present (student-id uint) (date uint))
  (match (get-attendance student-id date)
    record (get present record)
    false))

(define-public (mark-attendance (student-id uint) (date uint) (present bool) (notes (string-ascii 100)))
  (let ((current-block stacks-block-height))
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      (asserts! (is-some (get-student student-id)) ERR_STUDENT_NOT_FOUND)
      (asserts! (> date u0) ERR_INVALID_DATE)
      (asserts! (is-none (get-attendance student-id date)) ERR_ATTENDANCE_EXISTS)
      
      (map-set attendance-records
        { student-id: student-id, date: date }
        { present: present, recorded-block: current-block, notes: notes })
      
      (let ((current-stats (default-to 
                            { total-days: u0, present-days: u0, last-updated: u0 }
                            (get-attendance-stats student-id))))
        (map-set attendance-stats
          { student-id: student-id }
          { 
            total-days: (+ (get total-days current-stats) u1),
            present-days: (+ (get present-days current-stats) (if present u1 u0)),
            last-updated: current-block
          }))
      (ok true))))

(define-public (update-attendance (student-id uint) (date uint) (present bool) (notes (string-ascii 100)))
  (let ((current-block stacks-block-height)
        (old-record (unwrap! (get-attendance student-id date) ERR_ATTENDANCE_NOT_FOUND))
        (old-present (get present old-record)))
    (begin
      (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
      
      (map-set attendance-records
        { student-id: student-id, date: date }
        { present: present, recorded-block: current-block, notes: notes })
      
      (let ((current-stats (unwrap! (get-attendance-stats student-id) ERR_STUDENT_NOT_FOUND)))
        (map-set attendance-stats
          { student-id: student-id }
          (merge current-stats
            { 
              present-days: (+ (get present-days current-stats) 
                              (if present u1 u0) 
                              (if old-present (- u0 u1) u0)),
              last-updated: current-block
            })))
      (ok true))))