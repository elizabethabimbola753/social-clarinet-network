
;; title: ensemble-synchronization-protocol
;; version: 1.0.0
;; summary: Manages latency compensation, tempo synchronization, and pitch matching for clarinet players
;; description: Smart contract enabling real-time coordination of virtual ensemble performances

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-SESSION-NOT-FOUND (err u101))
(define-constant ERR-SESSION-FULL (err u102))
(define-constant ERR-ALREADY-JOINED (err u103))
(define-constant ERR-INVALID-TEMPO (err u104))
(define-constant ERR-INVALID-LATENCY (err u105))
(define-constant ERR-SESSION-ACTIVE (err u106))
(define-constant ERR-SESSION-INACTIVE (err u107))

;; Contract constants
(define-constant MAX-SESSION-SIZE u8)
(define-constant MIN-TEMPO u60)
(define-constant MAX-TEMPO u200)
(define-constant MAX-LATENCY-MS u1000)
(define-constant PITCH-STANDARD u440)

;; Data variables
(define-data-var session-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Performance session data structure
(define-map performance-sessions
  { session-id: uint }
  {
    conductor: principal,
    session-name: (string-ascii 50),
    target-tempo: uint,
    max-participants: uint,
    current-participants: uint,
    is-active: bool,
    start-time: uint,
    latency-compensation: uint,
    created-at: uint
  }
)

;; Session participants tracking
(define-map session-participants
  { session-id: uint, participant: principal }
  {
    joined-at: uint,
    instrument-role: (string-ascii 20),
    personal-latency: uint,
    pitch-adjustment: int,
    is-connected: bool
  }
)

;; Player performance metrics
(define-map player-metrics
  { player: principal }
  {
    total-sessions: uint,
    avg-latency: uint,
    sync-rating: uint,
    last-performance: uint
  }
)

;; Public function: Create new performance session
(define-public (create-performance-session 
    (session-name (string-ascii 50))
    (target-tempo uint)
    (max-participants uint))
  (let 
    (
      (session-id (+ (var-get session-counter) u1))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (and (>= target-tempo MIN-TEMPO) (<= target-tempo MAX-TEMPO)) ERR-INVALID-TEMPO)
    (asserts! (and (> max-participants u1) (<= max-participants MAX-SESSION-SIZE)) ERR-SESSION-FULL)
    
    (map-set performance-sessions
      { session-id: session-id }
      {
        conductor: tx-sender,
        session-name: session-name,
        target-tempo: target-tempo,
        max-participants: max-participants,
        current-participants: u0,
        is-active: false,
        start-time: u0,
        latency-compensation: u0,
        created-at: current-time
      }
    )
    
    (var-set session-counter session-id)
    (ok session-id)
  )
)

;; Public function: Join existing session
(define-public (join-session 
    (session-id uint)
    (instrument-role (string-ascii 20))
    (personal-latency uint))
  (let 
    (
      (session (unwrap! (map-get? performance-sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
      (participant-key { session-id: session-id, participant: tx-sender })
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (< personal-latency MAX-LATENCY-MS) ERR-INVALID-LATENCY)
    (asserts! (< (get current-participants session) (get max-participants session)) ERR-SESSION-FULL)
    (asserts! (is-none (map-get? session-participants participant-key)) ERR-ALREADY-JOINED)
    
    (map-set session-participants
      participant-key
      {
        joined-at: current-time,
        instrument-role: instrument-role,
        personal-latency: personal-latency,
        pitch-adjustment: 0,
        is-connected: true
      }
    )
    
    (map-set performance-sessions
      { session-id: session-id }
      (merge session { current-participants: (+ (get current-participants session) u1) })
    )
    
    (ok true)
  )
)

;; Public function: Start performance session
(define-public (start-session (session-id uint))
  (let 
    (
      (session (unwrap! (map-get? performance-sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (is-eq tx-sender (get conductor session)) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get current-participants session) u2) ERR-SESSION-INACTIVE)
    (asserts! (not (get is-active session)) ERR-SESSION-ACTIVE)
    
    (map-set performance-sessions
      { session-id: session-id }
      (merge session { 
        is-active: true,
        start-time: current-time
      })
    )
    
    (ok true)
  )
)

;; Public function: Adjust latency compensation
(define-public (compensate-latency 
    (session-id uint)
    (compensation-ms uint))
  (let 
    (
      (session (unwrap! (map-get? performance-sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get conductor session)) ERR-NOT-AUTHORIZED)
    (asserts! (<= compensation-ms MAX-LATENCY-MS) ERR-INVALID-LATENCY)
    
    (map-set performance-sessions
      { session-id: session-id }
      (merge session { latency-compensation: compensation-ms })
    )
    
    (ok true)
  )
)

;; Public function: Update pitch adjustment for participant
(define-public (adjust-pitch 
    (session-id uint)
    (pitch-offset int))
  (let 
    (
      (participant-key { session-id: session-id, participant: tx-sender })
      (participant-data (unwrap! (map-get? session-participants participant-key) ERR-NOT-AUTHORIZED))
      (session (unwrap! (map-get? performance-sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    )
    (asserts! (get is-active session) ERR-SESSION-INACTIVE)
    
    (map-set session-participants
      participant-key
      (merge participant-data { pitch-adjustment: pitch-offset })
    )
    
    (ok true)
  )
)

;; Public function: Finalize performance session
(define-public (finalize-performance (session-id uint))
  (let 
    (
      (session (unwrap! (map-get? performance-sessions { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get conductor session)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active session) ERR-SESSION-INACTIVE)
    
    (map-set performance-sessions
      { session-id: session-id }
      (merge session { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only function: Get session details
(define-read-only (get-session-info (session-id uint))
  (map-get? performance-sessions { session-id: session-id })
)

;; Read-only function: Get participant information
(define-read-only (get-participant-info (session-id uint) (participant principal))
  (map-get? session-participants { session-id: session-id, participant: participant })
)

;; Read-only function: Check if participant is in session
(define-read-only (is-participant (session-id uint) (participant principal))
  (is-some (map-get? session-participants { session-id: session-id, participant: participant }))
)

;; Read-only function: Get player metrics
(define-read-only (get-player-metrics (player principal))
  (map-get? player-metrics { player: player })
)

;; Read-only function: Get current session counter
(define-read-only (get-session-counter)
  (var-get session-counter)
)
