;; Route Optimization Rewards Contract
;; Rewards users for completing optimized delivery routes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-route (err u101))
(define-constant err-route-exists (err u102))
(define-constant err-route-not-found (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-completed (err u105))
(define-constant err-invalid-efficiency (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var reward-pool uint u0)
(define-data-var base-reward uint u1000)
(define-data-var efficiency-multiplier uint u150)
(define-data-var total-routes-completed uint u0)

;; Data Maps
(define-map routes 
  { route-id: uint }
  {
    driver: principal,
    distance: uint,
    waypoints: uint,
    optimal-distance: uint,
    completed: bool,
    efficiency-score: uint,
    reward-earned: uint,
    timestamp: uint
  }
)

(define-map driver-stats
  { driver: principal }
  {
    total-routes: uint,
    total-rewards: uint,
    avg-efficiency: uint,
    best-efficiency: uint
  }
)

(define-map route-counter { id: uint } { count: uint })

;; Private Functions
(define-private (calculate-reward (efficiency uint) (distance uint))
  (let
    (
      (base (var-get base-reward))
      (multiplier (var-get efficiency-multiplier))
      (distance-bonus (/ distance u10))
    )
    (if (>= efficiency u90)
      (+ base (+ (* base (/ multiplier u100)) distance-bonus))
      (if (>= efficiency u75)
        (+ base distance-bonus)
        (/ base u2)
      )
    )
  )
)

(define-private (calculate-efficiency (actual uint) (optimal uint))
  (if (> actual u0)
    (/ (* optimal u100) actual)
    u0
  )
)

(define-private (get-next-route-id)
  (let ((current (default-to u0 (get count (map-get? route-counter { id: u0 })))))
    (begin
      (map-set route-counter { id: u0 } { count: (+ current u1) })
      (+ current u1)
    )
  )
)

;; Read-Only Functions
(define-read-only (get-route (route-id uint))
  (map-get? routes { route-id: route-id })
)

(define-read-only (get-driver-stats (driver principal))
  (default-to
    { total-routes: u0, total-rewards: u0, avg-efficiency: u0, best-efficiency: u0 }
    (map-get? driver-stats { driver: driver })
  )
)

(define-read-only (get-reward-pool)
  (ok (var-get reward-pool))
)

(define-read-only (get-base-reward)
  (ok (var-get base-reward))
)

(define-read-only (get-total-routes)
  (ok (var-get total-routes-completed))
)

(define-read-only (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Public Functions
(define-public (fund-contract (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

(define-public (create-route (distance uint) (waypoints uint) (optimal-distance uint))
  (let
    (
      (route-id (get-next-route-id))
    )
    (asserts! (> distance u0) err-invalid-route)
    (asserts! (> waypoints u0) err-invalid-route)
    (asserts! (> optimal-distance u0) err-invalid-route)
    (asserts! (<= optimal-distance distance) err-invalid-route)
    (asserts! (is-none (map-get? routes { route-id: route-id })) err-route-exists)
    (ok (map-set routes
      { route-id: route-id }
      {
        driver: tx-sender,
        distance: distance,
        waypoints: waypoints,
        optimal-distance: optimal-distance,
        completed: false,
        efficiency-score: u0,
        reward-earned: u0,
        timestamp: block-height
      }
    ))
  )
)

(define-public (complete-route (route-id uint) (actual-distance uint))
  (let
    (
      (route (unwrap! (map-get? routes { route-id: route-id }) err-route-not-found))
      (efficiency (calculate-efficiency actual-distance (get optimal-distance route)))
      (reward (calculate-reward efficiency (get distance route)))
      (driver (get driver route))
      (stats (get-driver-stats driver))
    )
    (asserts! (is-eq tx-sender driver) err-unauthorized)
    (asserts! (not (get completed route)) err-already-completed)
    (asserts! (> actual-distance u0) err-invalid-route)
    (asserts! (<= efficiency u200) err-invalid-efficiency)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) reward) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? reward tx-sender driver)))
    
    (map-set routes
      { route-id: route-id }
      (merge route {
        completed: true,
        efficiency-score: efficiency,
        reward-earned: reward
      })
    )
    
    (map-set driver-stats
      { driver: driver }
      {
        total-routes: (+ (get total-routes stats) u1),
        total-rewards: (+ (get total-rewards stats) reward),
        avg-efficiency: (/ (+ (* (get avg-efficiency stats) (get total-routes stats)) efficiency) 
                          (+ (get total-routes stats) u1)),
        best-efficiency: (if (> efficiency (get best-efficiency stats)) 
                           efficiency 
                           (get best-efficiency stats))
      }
    )
    
    (var-set total-routes-completed (+ (var-get total-routes-completed) u1))
    (var-set reward-pool (- (var-get reward-pool) reward))
    (ok reward)
  )
)

(define-public (update-base-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-reward u0) err-invalid-route)
    (var-set base-reward new-reward)
    (ok true)
  )
)

(define-public (update-efficiency-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-multiplier u0) err-invalid-route)
    (var-set efficiency-multiplier new-multiplier)
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (ok true)
  )
)