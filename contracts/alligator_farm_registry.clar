;; title: alligator_farm_registry
;; version: 1.0.0
;; summary: Smart contract for Alligator Farm Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var farm-counter uint u0)
(define-data-var total-alligators uint u0)

(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 100),
    alligator-count: uint,
    created-at: uint,
    capacity: uint
  }
)

(define-map farm-alligators
  { farm-id: uint, alligator-id: uint }
  {
    name: (string-ascii 50),
    age: uint,
    weight: uint,
    registered-at: uint
  }
)

(define-map farm-owners
  { owner: principal }
  { farm-ids: (list 10 uint) }
)

(define-read-only (get-farm (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-alligator (farm-id uint) (alligator-id uint))
  (map-get? farm-alligators { farm-id: farm-id, alligator-id: alligator-id })
)

(define-read-only (get-total-farms)
  (var-get farm-counter)
)

(define-public (register-farm (name (string-ascii 100)) (location (string-ascii 100)) (capacity uint))
  (let
    (
      (farm-id (var-get farm-counter))
    )
    (if (> capacity u0)
      (begin
        (map-set farms
          { farm-id: farm-id }
          {
            owner: tx-sender,
            name: name,
            location: location,
            alligator-count: u0,
            created-at: burn-block-height,
            capacity: capacity
          }
        )
        (var-set farm-counter (+ farm-id u1))
        (ok farm-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (register-alligator (farm-id uint) (name (string-ascii 50)) (age uint) (weight uint))
  (match (map-get? farms { farm-id: farm-id })
    farm
    (if (is-eq (get owner farm) tx-sender)
      (if (< (get alligator-count farm) (get capacity farm))
        (let
          (
            (alligator-id (get alligator-count farm))
          )
          (map-set farm-alligators
            { farm-id: farm-id, alligator-id: alligator-id }
            {
              name: name,
              age: age,
              weight: weight,
              registered-at: burn-block-height
            }
          )
          (map-set farms
            { farm-id: farm-id }
            (merge farm { alligator-count: (+ (get alligator-count farm) u1) })
          )
          (var-set total-alligators (+ (var-get total-alligators) u1))
          (ok alligator-id)
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-alligator-weight (farm-id uint) (alligator-id uint) (new-weight uint))
  (match (map-get? farms { farm-id: farm-id })
    farm
    (if (is-eq (get owner farm) tx-sender)
      (match (map-get? farm-alligators { farm-id: farm-id, alligator-id: alligator-id })
        alligator
        (begin
          (map-set farm-alligators
            { farm-id: farm-id, alligator-id: alligator-id }
            (merge alligator { weight: new-weight })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (remove-alligator (farm-id uint) (alligator-id uint))
  (match (map-get? farms { farm-id: farm-id })
    farm
    (if (is-eq (get owner farm) tx-sender)
      (if (map-delete farm-alligators { farm-id: farm-id, alligator-id: alligator-id })
        (begin
          (map-set farms
            { farm-id: farm-id }
            (merge farm { alligator-count: (- (get alligator-count farm) u1) })
          )
          (var-set total-alligators (- (var-get total-alligators) u1))
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)
