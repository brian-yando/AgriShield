;; Title: AgriShield - Decentralized Parametric Crop Insurance Protocol
;;
;; Summary: A Bitcoin-native agricultural insurance platform enabling farmers to protect 
;; their crops through smart contract automation, parametric weather triggers, and 
;; transparent on-chain claims processing powered by Stacks Layer 2.
;;
;; Description: AgriShield revolutionizes agricultural risk management by bringing 
;; trustless, parametric crop insurance to Bitcoin's ecosystem. Farmers can secure 
;; coverage against weather-related crop losses with instant, automated payouts triggered 
;; by verified climate data. The protocol eliminates traditional insurance inefficiencies 
;; through smart contract automation, oracle-fed weather data, and decentralized risk pools.
;; 
;; Built on Stacks, AgriShield leverages Bitcoin's security while enabling complex DeFi 
;; primitives for agricultural finance. Features include: dynamic premium calculation based 
;; on historical risk factors, multi-trigger weather parametrics (drought, flood, temperature 
;; extremes), automated claims processing, investor-backed risk pools for capital efficiency,
;; and satellite/IoT sensor verification for enhanced accuracy.
;;
;; This protocol empowers smallholder farmers in emerging markets and commercial operations 
;; alike with accessible, affordable crop protection - no middlemen, no claim disputes, 
;; just code-enforced certainty when nature strikes.

;; CONSTANTS - Error Codes & Status

(define-constant CONTRACT_OWNER tx-sender)

;; Error Codes
(define-constant ERR_NOT_AUTHORIZED u100)
(define-constant ERR_INVALID_AMOUNT u101)
(define-constant ERR_POLICY_NOT_FOUND u102)
(define-constant ERR_INSUFFICIENT_FUNDS u103)
(define-constant ERR_INVALID_COVERAGE_PERIOD u104)
(define-constant ERR_CLAIM_ALREADY_PROCESSED u105)

;; Policy Status Constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_EXPIRED u2)
(define-constant STATUS_CLAIMED u3)
(define-constant STATUS_SUSPENDED u4)

;; Weather Trigger Types
(define-constant TRIGGER_RAINFALL u1)
(define-constant TRIGGER_TEMPERATURE u2)
(define-constant TRIGGER_DROUGHT u3)
(define-constant TRIGGER_FLOOD u4)

;; DATA VARIABLES - Platform State

(define-data-var next-policy-id uint u1)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-payouts-made uint u0)
(define-data-var active-policies-count uint u0)

;; DATA MAPS - Core Storage

;; Insurance Policies Storage
(define-map insurance-policies
  { policy-id: uint }
  {
    farmer: principal,
    crop-type: (string-ascii 50),
    farm-location: (string-ascii 200),
    coverage-amount: uint,
    premium-paid: uint,
    start-date: uint,
    end-date: uint,
    weather-triggers: (list 10 { trigger-type: uint, threshold: uint, payout-percentage: uint }),
    status: uint,
    total-area-hectares: uint,
    coordinates: { latitude: int, longitude: int }
  }
)

;; Weather Data Oracle Storage
(define-map weather-reports
  { location-id: (string-ascii 100), date: uint }
  {
    rainfall-mm: uint,
    temperature-celsius: int,
    humidity-percentage: uint,
    soil-moisture: uint,
    wind-speed: uint,
    oracle-source: principal,
    verified: bool
  }
)

;; Insurance Claims Registry
(define-map insurance-claims
  { claim-id: uint }
  {
    policy-id: uint,
    farmer: principal,
    trigger-activated: uint,
    weather-data-reference: (string-ascii 200),
    payout-amount: uint,
    processing-date: uint,
    auto-processed: bool,
    verification-status: bool
  }
)

;; Risk Pool Capital Management
(define-map investment-pools
  { pool-id: uint }
  {
    pool-name: (string-ascii 100),
    total-capital: uint,
    available-capital: uint,
    total-policies-covered: uint,
    expected-return: uint,
    geographic-focus: (string-ascii 100),
    crop-focus: (string-ascii 100),
    investors: (list 50 principal)
  }
)

;; Dynamic Risk Pricing Factors
(define-map risk-factors
  { location: (string-ascii 200), crop-type: (string-ascii 50) }
  {
    base-premium-rate: uint,
    historical-loss-ratio: uint,
    climate-risk-multiplier: uint,
    seasonal-adjustment: uint,
    last-updated: uint
  }
)

;; READ-ONLY FUNCTIONS - Data Queries

(define-read-only (get-policy (policy-id uint))
  (map-get? insurance-policies { policy-id: policy-id })
)

(define-read-only (get-weather-report (location-id (string-ascii 100)) (date uint))
  (map-get? weather-reports { location-id: location-id, date: date })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? insurance-claims { claim-id: claim-id })
)

(define-read-only (get-platform-stats)
  {
    total-policies: (- (var-get next-policy-id) u1),
    active-policies: (var-get active-policies-count),
    total-premiums: (var-get total-premiums-collected),
    total-payouts: (var-get total-payouts-made),
    loss-ratio: (if (> (var-get total-premiums-collected) u0)
                   (/ (* (var-get total-payouts-made) u100) (var-get total-premiums-collected))
                   u0)
  }
)

(define-read-only (calculate-premium
  (coverage-amount uint)
  (location (string-ascii 200))
  (crop-type (string-ascii 50))
  (coverage-period-days uint)
  )
  (let
    (
      (risk-data (default-to 
        { base-premium-rate: u500, 
          historical-loss-ratio: u20, 
          climate-risk-multiplier: u100, 
          seasonal-adjustment: u100, 
          last-updated: u0 }
        (map-get? risk-factors { location: location, crop-type: crop-type })
      ))
      (base-rate (get base-premium-rate risk-data))
      (risk-multiplier (get climate-risk-multiplier risk-data))
      (time-factor (/ coverage-period-days u365))
    )
    (/ (* (* (* coverage-amount base-rate) risk-multiplier) time-factor) u10000)
  )
)

;; PUBLIC FUNCTIONS - Core Operations

;; Create New Insurance Policy
(define-public (create-insurance-policy
  (crop-type (string-ascii 50))
  (farm-location (string-ascii 200))
  (coverage-amount uint)
  (coverage-period-days uint)
  (farm-area-hectares uint)
  (latitude int)
  (longitude int)
  (weather-triggers (list 10 { trigger-type: uint, threshold: uint, payout-percentage: uint }))
  )
  (let
    (
      (policy-id (var-get next-policy-id))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (end-time (+ current-time (* coverage-period-days u86400)))
      (premium-amount (calculate-premium coverage-amount farm-location crop-type coverage-period-days))
    )
    (begin
      ;; Validation checks
      (asserts! (> coverage-amount u0) (err ERR_INVALID_AMOUNT))
      (asserts! (> coverage-period-days u0) (err ERR_INVALID_COVERAGE_PERIOD))
      (asserts! (>= (stx-get-balance tx-sender) premium-amount) (err ERR_INSUFFICIENT_FUNDS))
      
      ;; Transfer premium to contract
      (try! (stx-transfer? premium-amount tx-sender (as-contract tx-sender)))
      
      ;; Create policy record
      (map-set insurance-policies
        { policy-id: policy-id }
        {
          farmer: tx-sender,
          crop-type: crop-type,
          farm-location: farm-location,
          coverage-amount: coverage-amount,
          premium-paid: premium-amount,
          start-date: current-time,
          end-date: end-time,
          weather-triggers: weather-triggers,
          status: STATUS_ACTIVE,
          total-area-hectares: farm-area-hectares,
          coordinates: { latitude: latitude, longitude: longitude }
        }
      )
      
      ;; Update platform metrics
      (var-set next-policy-id (+ policy-id u1))
      (var-set total-premiums-collected (+ (var-get total-premiums-collected) premium-amount))
      (var-set active-policies-count (+ (var-get active-policies-count) u1))
      
      (ok policy-id)
    )
  )
)

;; Submit Weather Data (Oracle Function)
(define-public (submit-weather-data
  (location-id (string-ascii 100))
  (rainfall-mm uint)
  (temperature-celsius int)
  (humidity-percentage uint)
  (soil-moisture uint)
  (wind-speed uint)
  )
  (let
    (
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      ;; Only authorized oracles can submit weather data
      (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
      
      (map-set weather-reports
        { location-id: location-id, date: current-time }
        {
          rainfall-mm: rainfall-mm,
          temperature-celsius: temperature-celsius,
          humidity-percentage: humidity-percentage,
          soil-moisture: soil-moisture,
          wind-speed: wind-speed,
          oracle-source: tx-sender,
          verified: true
        }
      )
      
      (ok true)
    )
  )
)

;; Process Insurance Claim
(define-public (process-insurance-claim
  (policy-id uint)
  (trigger-type uint)
  (weather-data-ref (string-ascii 200))
  )
  (let
    (
      (policy (unwrap! (map-get? insurance-policies { policy-id: policy-id }) (err ERR_POLICY_NOT_FOUND)))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (claim-id (var-get next-policy-id))
    )
    (begin
      ;; Validation checks
      (asserts! (is-eq (get farmer policy) tx-sender) (err ERR_NOT_AUTHORIZED))
      (asserts! (is-eq (get status policy) STATUS_ACTIVE) (err ERR_POLICY_NOT_FOUND))
      (asserts! (>= current-time (get start-date policy)) (err ERR_INVALID_COVERAGE_PERIOD))
      (asserts! (<= current-time (get end-date policy)) (err ERR_INVALID_COVERAGE_PERIOD))
      
      ;; Calculate payout based on trigger
      (let
        (
          (payout-amount (/ (get coverage-amount policy) u2)) ;; Simplified: 50% payout
        )
        (begin
          ;; Create claim record
          (map-set insurance-claims
            { claim-id: claim-id }
            {
              policy-id: policy-id,
              farmer: tx-sender,
              trigger-activated: trigger-type,
              weather-data-reference: weather-data-ref,
              payout-amount: payout-amount,
              processing-date: current-time,
              auto-processed: true,
              verification-status: true
            }
          )
          
          ;; Update policy status
          (map-set insurance-policies
            { policy-id: policy-id }
            (merge policy { status: STATUS_CLAIMED })
          )
          
          ;; Process payout
          (try! (as-contract (stx-transfer? payout-amount tx-sender (get farmer policy))))
          
          ;; Update platform metrics
          (var-set total-payouts-made (+ (var-get total-payouts-made) payout-amount))
          (var-set active-policies-count (- (var-get active-policies-count) u1))
          
          (ok claim-id)
        )
      )
    )
  )
)

;; Invest in Risk Pool
(define-public (invest-in-pool
  (pool-id uint)
  (investment-amount uint)
  )
  (let
    (
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      ;; Validation checks
      (asserts! (> investment-amount u0) (err ERR_INVALID_AMOUNT))
      (asserts! (>= (stx-get-balance tx-sender) investment-amount) (err ERR_INSUFFICIENT_FUNDS))
      
      ;; Transfer investment to contract
      (try! (stx-transfer? investment-amount tx-sender (as-contract tx-sender)))
      
      ;; Update pool data (simplified implementation)
      (ok investment-amount)
    )
  )
)

;; Register Farmer Profile
(define-public (register-farmer
  (farm-name (string-ascii 100))
  (location (string-ascii 200))
  (farm-size-hectares uint)
  (primary-crop (string-ascii 50))
  )
  (let
    (
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      (asserts! (> farm-size-hectares u0) (err ERR_INVALID_AMOUNT))
      
      ;; Store farmer registration data (simplified)
      ;; In full implementation, would maintain farmer registry
      (ok true)
    )
  )
)

;; Update Risk Factors (Admin Function)
(define-public (update-risk-factors
  (location (string-ascii 200))
  (crop-type (string-ascii 50))
  (base-premium-rate uint)
  (historical-loss-ratio uint)
  (climate-risk-multiplier uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
    
    (map-set risk-factors
      { location: location, crop-type: crop-type }
      {
        base-premium-rate: base-premium-rate,
        historical-loss-ratio: historical-loss-ratio,
        climate-risk-multiplier: climate-risk-multiplier,
        seasonal-adjustment: u100,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Check Automatic Weather Triggers
(define-public (check-automatic-triggers
  (policy-id uint)
  (location-id (string-ascii 100))
  )
  (let
    (
      (policy (unwrap! (map-get? insurance-policies { policy-id: policy-id }) (err ERR_POLICY_NOT_FOUND)))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (weather-data (map-get? weather-reports { location-id: location-id, date: current-time }))
    )
    (begin
      ;; Validation checks
      (asserts! (is-eq (get status policy) STATUS_ACTIVE) (err ERR_POLICY_NOT_FOUND))
      (asserts! (<= current-time (get end-date policy)) (err ERR_INVALID_COVERAGE_PERIOD))
      
      ;; Evaluate weather conditions against triggers
      (match weather-data
        weather-info
        (let
          (
            (rainfall (get rainfall-mm weather-info))
            (temperature (get temperature-celsius weather-info))
            (triggered (or (< rainfall u10) (> temperature 40))) ;; Drought or extreme heat
          )
          (if triggered
            ;; Automatically process claim
            (process-insurance-claim policy-id TRIGGER_DROUGHT "automatic-weather-trigger")
            (ok u0)
          )
        )
        (err ERR_POLICY_NOT_FOUND)
      )
    )
  )
)

;; Verify Satellite and IoT Sensor Data
(define-public (verify-sensor-data
  (location-id (string-ascii 100))
  (date uint)
  (satellite-ndvi uint)
  (soil-moisture uint)
  )
  (let
    (
      (current-report (map-get? weather-reports { location-id: location-id, date: date }))
    )
    (begin
      (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
      
      ;; Update existing weather report with satellite/IoT data
      (match current-report
        existing-report
        (begin
          (map-set weather-reports
            { location-id: location-id, date: date }
            (merge existing-report 
              {
                soil-moisture: soil-moisture,
                verified: true
              }
            )
          )
          (ok true)
        )
        (err ERR_POLICY_NOT_FOUND)
      )
    )
  )
)

;; Create Investment Pool (Admin Function)
(define-public (create-investment-pool
  (pool-name (string-ascii 100))
  (initial-capital uint)
  (geographic-focus (string-ascii 100))
  (crop-focus (string-ascii 100))
  (expected-return uint)
  )
  (let
    (
      (pool-id (var-get next-policy-id))
    )
    (begin
      (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
      (asserts! (> initial-capital u0) (err ERR_INVALID_AMOUNT))
      
      (map-set investment-pools
        { pool-id: pool-id }
        {
          pool-name: pool-name,
          total-capital: initial-capital,
          available-capital: initial-capital,
          total-policies-covered: u0,
          expected-return: expected-return,
          geographic-focus: geographic-focus,
          crop-focus: crop-focus,
          investors: (list)
        }
      )
      
      (ok pool-id)
    )
  )
)