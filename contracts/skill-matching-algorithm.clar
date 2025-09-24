
;; title: skill-matching-algorithm
;; version: 1.0.0
;; summary: Analyzes playing ability, musical preferences, and improvement goals to connect compatible clarinet players
;; description: Smart contract for optimal partnership matching and skill development tracking

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PLAYER-NOT-FOUND (err u201))
(define-constant ERR-INVALID-SKILL-LEVEL (err u202))
(define-constant ERR-INVALID-PREFERENCE (err u203))
(define-constant ERR-ALREADY-REGISTERED (err u204))
(define-constant ERR-PARTNERSHIP-NOT-FOUND (err u206))
(define-constant ERR-INVALID-RATING (err u207))
(define-constant ERR-SELF-RATING (err u208))

;; Contract constants
(define-constant MIN-SKILL-LEVEL u1)
(define-constant MAX-SKILL-LEVEL u10)
(define-constant MIN-EXPERIENCE u0)
(define-constant MAX-EXPERIENCE u50)
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)
(define-constant SKILL-TOLERANCE u2)

;; Data variables
(define-data-var total-players uint u0)
(define-data-var partnership-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Player profile data structure
(define-map player-profiles
  { player: principal }
  {
    display-name: (string-ascii 50),
    skill-level: uint,
    experience-years: uint,
    primary-genre: (string-ascii 30),
    practice-frequency: uint,
    improvement-goals: (string-ascii 100),
    preferred-session-length: uint,
    timezone-offset: int,
    is-seeking-partner: bool,
    total-partnerships: uint,
    average-rating: uint,
    registration-time: uint,
    last-active: uint
  }
)

;; Skill assessment data
(define-map skill-assessments
  { player: principal }
  {
    technical-proficiency: uint,
    sight-reading-ability: uint,
    rhythm-accuracy: uint,
    tone-quality: uint,
    ensemble-skills: uint,
    musical-interpretation: uint,
    last-assessment: uint,
    total-assessments: uint
  }
)

;; Partnership records
(define-map partnerships
  { partnership-id: uint }
  {
    player1: principal,
    player2: principal,
    match-score: uint,
    partnership-type: (string-ascii 20),
    start-date: uint,
    end-date: (optional uint),
    status: (string-ascii 20),
    session-count: uint,
    mutual-rating: uint,
    created-by-algorithm: bool
  }
)

;; Partnership ratings
(define-map partnership-ratings
  { partnership-id: uint, rater: principal }
  {
    technical-compatibility: uint,
    communication-quality: uint,
    reliability: uint,
    improvement-impact: uint,
    overall-satisfaction: uint,
    feedback-text: (string-ascii 200),
    rating-date: uint
  }
)

;; Public function: Register new player profile
(define-public (register-player
    (display-name (string-ascii 50))
    (skill-level uint)
    (experience-years uint)
    (primary-genre (string-ascii 30))
    (practice-frequency uint)
    (improvement-goals (string-ascii 100))
    (preferred-session-length uint)
    (timezone-offset int))
  (let
    (
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (existing-profile (map-get? player-profiles { player: tx-sender }))
    )
    (asserts! (is-none existing-profile) ERR-ALREADY-REGISTERED)
    (asserts! (and (>= skill-level MIN-SKILL-LEVEL) (<= skill-level MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (<= experience-years MAX-EXPERIENCE) ERR-INVALID-PREFERENCE)
    (asserts! (> practice-frequency u0) ERR-INVALID-PREFERENCE)
    
    (map-set player-profiles
      { player: tx-sender }
      {
        display-name: display-name,
        skill-level: skill-level,
        experience-years: experience-years,
        primary-genre: primary-genre,
        practice-frequency: practice-frequency,
        improvement-goals: improvement-goals,
        preferred-session-length: preferred-session-length,
        timezone-offset: timezone-offset,
        is-seeking-partner: true,
        total-partnerships: u0,
        average-rating: u0,
        registration-time: current-time,
        last-active: current-time
      }
    )
    
    (map-set skill-assessments
      { player: tx-sender }
      {
        technical-proficiency: skill-level,
        sight-reading-ability: skill-level,
        rhythm-accuracy: skill-level,
        tone-quality: skill-level,
        ensemble-skills: skill-level,
        musical-interpretation: skill-level,
        last-assessment: current-time,
        total-assessments: u1
      }
    )
    
    (var-set total-players (+ (var-get total-players) u1))
    (ok true)
  )
)

;; Public function: Update skill assessment
(define-public (assess-skill-level
    (technical uint)
    (sight-reading uint)
    (rhythm uint)
    (tone uint)
    (ensemble uint)
    (interpretation uint))
  (let
    (
      (player-profile (unwrap! (map-get? player-profiles { player: tx-sender }) ERR-PLAYER-NOT-FOUND))
      (current-assessment (unwrap! (map-get? skill-assessments { player: tx-sender }) ERR-PLAYER-NOT-FOUND))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (and (>= technical MIN-SKILL-LEVEL) (<= technical MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (and (>= sight-reading MIN-SKILL-LEVEL) (<= sight-reading MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (and (>= rhythm MIN-SKILL-LEVEL) (<= rhythm MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (and (>= tone MIN-SKILL-LEVEL) (<= tone MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (and (>= ensemble MIN-SKILL-LEVEL) (<= ensemble MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    (asserts! (and (>= interpretation MIN-SKILL-LEVEL) (<= interpretation MAX-SKILL-LEVEL)) ERR-INVALID-SKILL-LEVEL)
    
    (let
      (
        (avg-skill (/ (+ technical sight-reading rhythm tone ensemble interpretation) u6))
      )
      
      (map-set skill-assessments
        { player: tx-sender }
        {
          technical-proficiency: technical,
          sight-reading-ability: sight-reading,
          rhythm-accuracy: rhythm,
          tone-quality: tone,
          ensemble-skills: ensemble,
          musical-interpretation: interpretation,
          last-assessment: current-time,
          total-assessments: (+ (get total-assessments current-assessment) u1)
        }
      )
      
      (map-set player-profiles
        { player: tx-sender }
        (merge player-profile {
          skill-level: avg-skill,
          last-active: current-time
        })
      )
      
      (ok avg-skill)
    )
  )
)

;; Public function: Find compatible practice partners
(define-public (find-compatible-partners)
  (let
    (
      (seeker-profile (unwrap! (map-get? player-profiles { player: tx-sender }) ERR-PLAYER-NOT-FOUND))
    )
    (asserts! (get is-seeking-partner seeker-profile) ERR-NOT-AUTHORIZED)
    
    (map-set player-profiles
      { player: tx-sender }
      (merge seeker-profile { last-active: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))) })
    )
    
    (ok (calculate-compatibility-score 
         (get skill-level seeker-profile)
         (get experience-years seeker-profile)
         (get practice-frequency seeker-profile)))
  )
)

;; Public function: Create partnership between two players
(define-public (create-partnership 
    (partner principal)
    (partnership-type (string-ascii 20)))
  (let
    (
      (partnership-id (+ (var-get partnership-counter) u1))
      (player1-profile (unwrap! (map-get? player-profiles { player: tx-sender }) ERR-PLAYER-NOT-FOUND))
      (player2-profile (unwrap! (map-get? player-profiles { player: partner }) ERR-PLAYER-NOT-FOUND))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (match-score (calculate-match-score 
                    (get skill-level player1-profile)
                    (get skill-level player2-profile)
                    (get practice-frequency player1-profile)
                    (get practice-frequency player2-profile)))
    )
    (asserts! (not (is-eq tx-sender partner)) ERR-SELF-RATING)
    (asserts! (get is-seeking-partner player1-profile) ERR-NOT-AUTHORIZED)
    (asserts! (get is-seeking-partner player2-profile) ERR-NOT-AUTHORIZED)
    
    (map-set partnerships
      { partnership-id: partnership-id }
      {
        player1: tx-sender,
        player2: partner,
        match-score: match-score,
        partnership-type: partnership-type,
        start-date: current-time,
        end-date: none,
        status: "active",
        session-count: u0,
        mutual-rating: u0,
        created-by-algorithm: true
      }
    )
    
    (map-set player-profiles
      { player: tx-sender }
      (merge player1-profile { 
        total-partnerships: (+ (get total-partnerships player1-profile) u1),
        is-seeking-partner: false
      })
    )
    
    (map-set player-profiles
      { player: partner }
      (merge player2-profile { 
        total-partnerships: (+ (get total-partnerships player2-profile) u1),
        is-seeking-partner: false
      })
    )
    
    (var-set partnership-counter partnership-id)
    (ok partnership-id)
  )
)

;; Public function: Rate a partnership experience
(define-public (rate-partnership
    (partnership-id uint)
    (technical uint)
    (communication uint)
    (reliability uint)
    (improvement uint)
    (overall uint)
    (feedback (string-ascii 200)))
  (let
    (
      (partnership (unwrap! (map-get? partnerships { partnership-id: partnership-id }) ERR-PARTNERSHIP-NOT-FOUND))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (or (is-eq tx-sender (get player1 partnership)) 
                  (is-eq tx-sender (get player2 partnership))) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= technical MIN-RATING) (<= technical MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (and (>= communication MIN-RATING) (<= communication MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (and (>= reliability MIN-RATING) (<= reliability MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (and (>= improvement MIN-RATING) (<= improvement MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (and (>= overall MIN-RATING) (<= overall MAX-RATING)) ERR-INVALID-RATING)
    
    (map-set partnership-ratings
      { partnership-id: partnership-id, rater: tx-sender }
      {
        technical-compatibility: technical,
        communication-quality: communication,
        reliability: reliability,
        improvement-impact: improvement,
        overall-satisfaction: overall,
        feedback-text: feedback,
        rating-date: current-time
      }
    )
    
    (try! (update-player-rating tx-sender overall))
    (ok true)
  )
)

;; Read-only function: Get player profile
(define-read-only (get-player-profile (player principal))
  (map-get? player-profiles { player: player })
)

;; Read-only function: Get skill assessment
(define-read-only (get-skill-assessment (player principal))
  (map-get? skill-assessments { player: player })
)

;; Read-only function: Get partnership details
(define-read-only (get-partnership-info (partnership-id uint))
  (map-get? partnerships { partnership-id: partnership-id })
)

;; Read-only function: Get partnership rating
(define-read-only (get-partnership-rating (partnership-id uint) (rater principal))
  (map-get? partnership-ratings { partnership-id: partnership-id, rater: rater })
)

;; Read-only function: Check if player is seeking partners
(define-read-only (is-seeking-partner (player principal))
  (match (map-get? player-profiles { player: player })
    profile (get is-seeking-partner profile)
    false
  )
)

;; Read-only function: Get total registered players
(define-read-only (get-total-players)
  (var-get total-players)
)

;; Read-only function: Get partnership counter
(define-read-only (get-partnership-counter)
  (var-get partnership-counter)
)

;; Private function: Calculate compatibility score
(define-private (calculate-compatibility-score (skill uint) (experience uint) (frequency uint))
  (let
    (
      (skill-score (if (<= skill u5) (* skill u10) (* skill u8)))
      (exp-score (if (<= experience u10) (* experience u5) u50))
      (freq-score (* frequency u10))
    )
    (/ (+ skill-score exp-score freq-score) u3)
  )
)

;; Private function: Calculate match score between two players
(define-private (calculate-match-score (skill1 uint) (skill2 uint) (freq1 uint) (freq2 uint))
  (let
    (
      (skill-diff (if (> skill1 skill2) (- skill1 skill2) (- skill2 skill1)))
      (freq-diff (if (> freq1 freq2) (- freq1 freq2) (- freq2 freq1)))
      (skill-compatibility (if (<= skill-diff SKILL-TOLERANCE) u100 
                           (- u100 (* skill-diff u20))))
      (freq-compatibility (- u100 (* freq-diff u10)))
    )
    (/ (+ skill-compatibility freq-compatibility) u2)
  )
)

;; Private function: Update player rating
(define-private (update-player-rating (player principal) (new-rating uint))
  (let
    (
      (player-profile (unwrap! (map-get? player-profiles { player: player }) ERR-PLAYER-NOT-FOUND))
      (current-avg (get average-rating player-profile))
      (total-partnerships (get total-partnerships player-profile))
      (updated-avg (if (is-eq current-avg u0) 
                       new-rating
                       (/ (+ (* current-avg total-partnerships) new-rating) (+ total-partnerships u1))))
    )
    (map-set player-profiles
      { player: player }
      (merge player-profile { average-rating: updated-avg })
    )
    (ok true)
  )
)
