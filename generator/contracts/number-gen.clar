;; Random Number Generator Contract
;; A robust RNG contract with multiple entropy sources and configurable parameters

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_RANGE (err u101))
(define-constant ERR_INSUFFICIENT_ENTROPY (err u102))
(define-constant ERR_PAUSED (err u103))
(define-constant ERR_INVALID_SEED (err u104))
(define-constant ERR_COOLDOWN_ACTIVE (err u105))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var entropy-pool uint u0)
(define-data-var nonce uint u0)
(define-data-var min-entropy-threshold uint u1000)
(define-data-var cooldown-period uint u10)

;; Maps
(define-map user-last-request principal uint)
(define-map authorized-callers principal bool)
(define-map request-history uint {requester: principal, result: uint, block-height: uint})

;; Private Functions
(define-private (is-authorized (caller principal))
  (or (is-eq caller CONTRACT_OWNER)
      (default-to false (map-get? authorized-callers caller))))

(define-private (update-entropy)
  (let ((current-entropy (var-get entropy-pool))
        (block-entropy (mod (+ block-height stx-liquid-supply) u999999))
        ;; Simplified entropy generation without buffer slicing
        (tx-entropy (mod (+ block-height burn-block-height) u1000)))
    (var-set entropy-pool (+ current-entropy block-entropy tx-entropy))))

(define-private (generate-seed)
  (let ((current-nonce (var-get nonce))
        (block-data (+ block-height burn-block-height))
        (entropy (var-get entropy-pool)))
    (var-set nonce (+ current-nonce u1))
    (+ (* block-data entropy) current-nonce)))

(define-private (generate-preview-seed)
  (let ((current-nonce (var-get nonce))
        (block-data (+ block-height burn-block-height))
        (entropy (var-get entropy-pool)))
    ;; Don't increment nonce for preview - just simulate what it would be
    (+ (* block-data entropy) current-nonce)))

(define-private (check-cooldown (caller principal))
  (let ((last-request (default-to u0 (map-get? user-last-request caller)))
        (current-block block-height)
        (cooldown (var-get cooldown-period)))
    (>= (- current-block last-request) cooldown)))

;; Read-only Functions
(define-read-only (get-contract-info)
  {
    paused: (var-get contract-paused),
    entropy-pool: (var-get entropy-pool),
    nonce: (var-get nonce),
    min-threshold: (var-get min-entropy-threshold),
    cooldown: (var-get cooldown-period)
  })

(define-read-only (get-user-last-request (user principal))
  (map-get? user-last-request user))

(define-read-only (get-request-history (request-id uint))
  (map-get? request-history request-id))

(define-read-only (is-caller-authorized (caller principal))
  (is-authorized caller))

(define-read-only (preview-random (min-val uint) (max-val uint))
  (if (>= min-val max-val)
      (err ERR_INVALID_RANGE)
      (let ((range (- max-val min-val))
            ;; Use preview seed function that doesn't modify state
            (seed (generate-preview-seed)))
        (ok (+ min-val (mod seed range))))))

;; Public Functions
(define-public (generate-random (min-val uint) (max-val uint))
  (begin
    (asserts! (not (var-get contract-paused)) ERR_PAUSED)
    (asserts! (< min-val max-val) ERR_INVALID_RANGE)
    (asserts! (check-cooldown tx-sender) ERR_COOLDOWN_ACTIVE)
    (asserts! (>= (var-get entropy-pool) (var-get min-entropy-threshold)) ERR_INSUFFICIENT_ENTROPY)
    
    (update-entropy)
    (let ((range (- max-val min-val))
          (seed (generate-seed))
          (random-num (+ min-val (mod seed range)))
          (current-nonce (var-get nonce)))
      
      (map-set user-last-request tx-sender block-height)
      (map-set request-history current-nonce 
        {requester: tx-sender, result: random-num, block-height: block-height})
      
      (ok random-num))))

(define-public (generate-secure-random (min-val uint) (max-val uint) (user-seed uint))
  (begin
    (asserts! (not (var-get contract-paused)) ERR_PAUSED)
    (asserts! (< min-val max-val) ERR_INVALID_RANGE)
    (asserts! (> user-seed u0) ERR_INVALID_SEED)
    (asserts! (check-cooldown tx-sender) ERR_COOLDOWN_ACTIVE)
    (asserts! (>= (var-get entropy-pool) (var-get min-entropy-threshold)) ERR_INSUFFICIENT_ENTROPY)
    
    (update-entropy)
    (let ((range (- max-val min-val))
          (base-seed (generate-seed))
          (enhanced-seed (+ base-seed user-seed))
          (random-num (+ min-val (mod enhanced-seed range)))
          (current-nonce (var-get nonce)))
      
      (map-set user-last-request tx-sender block-height)
      (map-set request-history current-nonce 
        {requester: tx-sender, result: random-num, block-height: block-height})
      
      (ok random-num))))

(define-public (add-entropy (additional-entropy uint))
  (begin
    ;; Added validation to prevent entropy overflow and ensure reasonable values
    (asserts! (and (> additional-entropy u0) (<= additional-entropy u1000000)) ERR_INVALID_RANGE)
    (var-set entropy-pool (+ (var-get entropy-pool) additional-entropy))
    (ok true)))

;; Admin Functions
(define-public (set-authorized-caller (caller principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    ;; Added validation to prevent setting contract owner as unauthorized
    (asserts! (not (and (is-eq caller CONTRACT_OWNER) (is-eq authorized false))) ERR_INVALID_RANGE)
    (map-set authorized-callers caller authorized)
    (ok true)))

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))))

(define-public (update-min-entropy-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    ;; Added validation to ensure threshold is within reasonable bounds
    (asserts! (and (>= new-threshold u100) (<= new-threshold u10000000)) ERR_INVALID_RANGE)
    (var-set min-entropy-threshold new-threshold)
    (ok true)))

(define-public (update-cooldown-period (new-cooldown uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    ;; Added validation to ensure cooldown period is within reasonable bounds (1-1000 blocks)
    (asserts! (and (>= new-cooldown u1) (<= new-cooldown u1000)) ERR_INVALID_RANGE)
    (var-set cooldown-period new-cooldown)
    (ok true)))

;; Initialization function (call once after deployment)
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (var-get entropy-pool) u0) (err u106)) ;; Already initialized
    (var-set entropy-pool (mod (+ block-height stx-liquid-supply) u999999))
    (ok true)))

;; Helper Functions
;; Helper Functions - removed principal-to-buff as principal-to-ascii doesn't exist
