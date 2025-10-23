;; Food Safety Training Platform
;; Education system for course development, certification programs, compliance training, and documentation

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-certified (err u103))

(define-map courses
  { course-id: uint }
  {
    title: (string-utf8 150),
    topic: (string-ascii 50),
    duration-hours: uint,
    instructor: principal,
    status: (string-ascii 20),
    created-date: uint
  }
)

(define-map certification-programs
  { program-id: uint }
  {
    program-name: (string-utf8 150),
    requirements: (string-utf8 300),
    validity-period: uint,
    coordinator: principal,
    status: (string-ascii 20)
  }
)

(define-map student-certifications
  { student: principal, program-id: uint }
  {
    issue-date: uint,
    expiry-date: uint,
    certification-number: (string-ascii 30),
    status: (string-ascii 20)
  }
)

(define-map compliance-training
  { training-id: uint }
  {
    regulation-type: (string-ascii 50),
    content: (string-utf8 300),
    required-for: (string-utf8 100),
    trainer: principal,
    last-updated: uint
  }
)

(define-map training-documentation
  { doc-id: uint }
  {
    student: principal,
    course-id: uint,
    completion-date: uint,
    score: uint,
    certificate-issued: bool
  }
)

(define-data-var course-nonce uint u0)
(define-data-var program-nonce uint u0)
(define-data-var training-nonce uint u0)
(define-data-var doc-nonce uint u0)

(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-certification-program (program-id uint))
  (map-get? certification-programs { program-id: program-id })
)

(define-read-only (get-student-certification (student principal) (program-id uint))
  (map-get? student-certifications { student: student, program-id: program-id })
)

(define-read-only (get-compliance-training (training-id uint))
  (map-get? compliance-training { training-id: training-id })
)

(define-read-only (get-training-doc (doc-id uint))
  (map-get? training-documentation { doc-id: doc-id })
)

(define-public (create-course
  (title (string-utf8 150))
  (topic (string-ascii 50))
  (duration-hours uint))
  (let
    ((course-id (+ (var-get course-nonce) u1)))
    (map-set courses
      { course-id: course-id }
      {
        title: title,
        topic: topic,
        duration-hours: duration-hours,
        instructor: tx-sender,
        status: "draft",
        created-date: stacks-block-height
      }
    )
    (var-set course-nonce course-id)
    (ok course-id)
  )
)

(define-public (update-course-status (course-id uint) (new-status (string-ascii 20)))
  (let
    ((course (unwrap! (get-course course-id) err-not-found)))
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get instructor course))) err-unauthorized)
    (map-set courses
      { course-id: course-id }
      (merge course { status: new-status })
    )
    (ok true)
  )
)

(define-public (establish-certification-program
  (program-name (string-utf8 150))
  (requirements (string-utf8 300))
  (validity-period uint))
  (let
    ((program-id (+ (var-get program-nonce) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set certification-programs
      { program-id: program-id }
      {
        program-name: program-name,
        requirements: requirements,
        validity-period: validity-period,
        coordinator: tx-sender,
        status: "active"
      }
    )
    (var-set program-nonce program-id)
    (ok program-id)
  )
)

(define-public (issue-certification
  (student principal)
  (program-id uint)
  (certification-number (string-ascii 30)))
  (let
    ((program (unwrap! (get-certification-program program-id) err-not-found))
     (validity (get validity-period program)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (get-student-certification student program-id)) err-already-certified)
    (map-set student-certifications
      { student: student, program-id: program-id }
      {
        issue-date: stacks-block-height,
        expiry-date: (+ stacks-block-height validity),
        certification-number: certification-number,
        status: "active"
      }
    )
    (ok true)
  )
)

(define-public (create-compliance-training
  (regulation-type (string-ascii 50))
  (content (string-utf8 300))
  (required-for (string-utf8 100)))
  (let
    ((training-id (+ (var-get training-nonce) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set compliance-training
      { training-id: training-id }
      {
        regulation-type: regulation-type,
        content: content,
        required-for: required-for,
        trainer: tx-sender,
        last-updated: stacks-block-height
      }
    )
    (var-set training-nonce training-id)
    (ok training-id)
  )
)

(define-public (document-training-completion
  (student principal)
  (course-id uint)
  (score uint)
  (certificate-issued bool))
  (let
    ((doc-id (+ (var-get doc-nonce) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (get-course course-id)) err-not-found)
    (map-set training-documentation
      { doc-id: doc-id }
      {
        student: student,
        course-id: course-id,
        completion-date: stacks-block-height,
        score: score,
        certificate-issued: certificate-issued
      }
    )
    (var-set doc-nonce doc-id)
    (ok doc-id)
  )
)

