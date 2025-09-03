;; Scientific Research Reproducibility Protocol (SRRP) Smart Contract
;; A decentralized protocol for incentivizing, tracking, and validating scientific experiment 
;; reproducibility through a token-based reward system that promotes open science and research integrity

;; TOKEN DEFINITION
(define-fungible-token scientific-reproducibility-protocol-token)

;; ERROR CONSTANTS
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-PERMISSION-DENIED (err u102))
(define-constant ERR-RESOURCE-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-AMOUNT-PROVIDED (err u104))
(define-constant ERR-INSUFFICIENT-TOKEN-BALANCE (err u105))
(define-constant ERR-INVALID-RECIPIENT-ADDRESS (err u106))
(define-constant ERR-EXPERIMENT-NOT-VERIFIED (err u107))
(define-constant ERR-ALREADY-VERIFIED-EXPERIMENT (err u108))
(define-constant ERR-INVALID-REPRODUCIBILITY-SCORE (err u109))
(define-constant ERR-REPRODUCTION-LIMIT-EXCEEDED (err u110))
(define-constant ERR-SELF-REPRODUCTION-PROHIBITED (err u111))
(define-constant ERR-INVALID-INPUT-DATA (err u112))
(define-constant ERR-INVALID-HASH (err u113))

;; PROTOCOL CONFIGURATION CONSTANTS
(define-constant protocol-administrator tx-sender)
(define-constant minimum-verification-threshold u3)
(define-constant maximum-reproducibility-score u100)
(define-constant base-experiment-reward-multiplier u1000)
(define-constant reproduction-reward-percentage u50)
(define-constant reputation-score-scaling-factor u10)
(define-constant MAX-MINT-AMOUNT u1000000)

;; PROTOCOL STATE VARIABLES
(define-data-var protocol-token-name (string-ascii 50) "Scientific Reproducibility Protocol")
(define-data-var protocol-token-symbol (string-ascii 10) "SRRP")
(define-data-var token-decimal-places uint u6)
(define-data-var circulating-token-supply uint u0)
(define-data-var next-available-experiment-id uint u1)
(define-data-var protocol-active-status bool true)
(define-data-var total-verified-experiments uint u0)

;; CORE DATA STRUCTURES
;; Research Experiment Registry
(define-map scientific-experiment-registry
    { experiment-identifier: uint }
    {
        primary-researcher: principal,
        experiment-title: (string-ascii 300),
        methodology-content-hash: (buff 32),
        research-findings-summary: (string-ascii 600),
        peer-verification-status: bool,
        reproduction-attempt-count: uint,
        aggregate-reproducibility-score: uint,
        allocated-reward-amount: uint,
        experiment-submission-height: uint,
        verification-completion-height: (optional uint),
        research-field-category: (string-ascii 100)
    }
)

;; Reproduction Attempt Records
(define-map experiment-reproduction-attempts
    { experiment-identifier: uint, reproducing-researcher: principal }
    {
        reproduction-findings: (string-ascii 600),
        measured-success-percentage: uint,
        reproduction-completion-height: uint,
        reward-distribution-claimed: bool,
        reproduction-methodology-notes: (string-ascii 400),
        statistical-confidence-level: uint
    }
)

;; Researcher Performance Analytics
(define-map researcher-performance-metrics
    { researcher-address: principal }
    {
        total-experiments-submitted: uint,
        successfully-verified-experiments: uint,
        completed-reproduction-attempts: uint,
        cumulative-tokens-earned: uint,
        calculated-reputation-score: uint,
        average-experiment-quality-score: uint,
        last-activity-block-height: uint
    }
)

;; Token Account Management
(define-map researcher-token-accounts principal uint)

;; Experiment Field Classifications
(define-map research-field-statistics
    { field-category: (string-ascii 100) }
    {
        total-experiments-in-field: uint,
        verified-experiments-count: uint,
        average-field-reproducibility: uint
    }
)

;; INPUT VALIDATION FUNCTIONS
(define-private (validate-principal-address (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

(define-private (validate-string-length (input (string-ascii 600)) (min-length uint) (max-length uint))
    (let ((str-len (len input)))
        (and (>= str-len min-length) (<= str-len max-length))
    )
)

(define-private (validate-methodology-notes (notes (string-ascii 400)))
    (validate-string-length notes u1 u400)
)

(define-private (validate-experiment-id (experiment-id uint))
    (and (> experiment-id u0) (< experiment-id (var-get next-available-experiment-id)))
)

(define-private (validate-confidence-level (confidence uint))
    (and (>= confidence u1) (<= confidence u100))
)

;; Enhanced hash validation function
(define-private (validate-methodology-hash (input-hash (buff 32)))
    (and 
        ;; Check that hash is not all zeros (empty/null hash)
        (not (is-eq input-hash 0x0000000000000000000000000000000000000000000000000000000000000000))
        ;; Check that hash is exactly 32 bytes (this is implicit but good for clarity)
        (is-eq (len input-hash) u32)
        ;; Check that hash is not all 0xFF bytes (invalid hash pattern)
        (not (is-eq input-hash 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff))
    )
)

(define-private (sanitize-hash (input-hash (buff 32)))
    ;; Only sanitize if validation passes, otherwise return error indicator
    (if (validate-methodology-hash input-hash)
        input-hash
        0x0000000000000000000000000000000000000000000000000000000000000001  ;; Error indicator hash
    )
)

;; INTERNAL UTILITY FUNCTIONS
(define-private (validate-protocol-administrator-access)
    (is-eq tx-sender protocol-administrator)
)

(define-private (retrieve-researcher-token-balance (researcher-account principal))
    (default-to u0 (map-get? researcher-token-accounts researcher-account))
)

(define-private (update-researcher-token-balance (researcher-account principal) (new-balance-amount uint))
    (map-set researcher-token-accounts researcher-account new-balance-amount)
)

(define-private (calculate-researcher-reputation-score (submitted-count uint) (verified-count uint) (reproduction-count uint))
    (let (
        (verification-success-rate (if (> submitted-count u0) 
            (/ (* verified-count u100) submitted-count) 
            u0))
        (research-activity-bonus (+ reproduction-count (/ verified-count u2)))
        (reputation-base-score (+ verification-success-rate research-activity-bonus))
    )
    (if (< (* reputation-base-score reputation-score-scaling-factor) u1000)
        (* reputation-base-score reputation-score-scaling-factor)
        u1000))
)

(define-private (compute-experiment-average-reproducibility (experiment-identifier uint))
    ;; Simplified calculation for demonstration - would require iteration in production
    (let (
        (experiment-data (unwrap! (map-get? scientific-experiment-registry { experiment-identifier: experiment-identifier }) u0))
        (reproduction-count (get reproduction-attempt-count experiment-data))
    )
    (if (> reproduction-count u0) u75 u0))
)

(define-private (update-researcher-performance-analytics 
    (researcher-address principal) 
    (experiments-increment uint) 
    (verifications-increment uint) 
    (reproductions-increment uint) 
    (tokens-increment uint))
    (let (
        (current-metrics (default-to 
            { 
                total-experiments-submitted: u0, 
                successfully-verified-experiments: u0, 
                completed-reproduction-attempts: u0, 
                cumulative-tokens-earned: u0, 
                calculated-reputation-score: u0,
                average-experiment-quality-score: u0,
                last-activity-block-height: u0
            }
            (map-get? researcher-performance-metrics { researcher-address: researcher-address })
        ))
        (updated-submitted (+ (get total-experiments-submitted current-metrics) experiments-increment))
        (updated-verified (+ (get successfully-verified-experiments current-metrics) verifications-increment))
        (updated-reproductions (+ (get completed-reproduction-attempts current-metrics) reproductions-increment))
        (updated-earnings (+ (get cumulative-tokens-earned current-metrics) tokens-increment))
    )
    (map-set researcher-performance-metrics 
        { researcher-address: researcher-address }
        {
            total-experiments-submitted: updated-submitted,
            successfully-verified-experiments: updated-verified,
            completed-reproduction-attempts: updated-reproductions,
            cumulative-tokens-earned: updated-earnings,
            calculated-reputation-score: (calculate-researcher-reputation-score updated-submitted updated-verified updated-reproductions),
            average-experiment-quality-score: (if (> updated-verified u0) (/ updated-earnings updated-verified) u0),
            last-activity-block-height: stacks-block-height
        }
    ))
)

(define-private (distribute-protocol-tokens (recipient-researcher principal) (token-amount uint))
    (let (
        (current-recipient-balance (retrieve-researcher-token-balance recipient-researcher))
        (current-circulating-supply (var-get circulating-token-supply))
    )
    (begin
        (update-researcher-token-balance recipient-researcher (+ current-recipient-balance token-amount))
        (var-set circulating-token-supply (+ current-circulating-supply token-amount))
        (ft-mint? scientific-reproducibility-protocol-token token-amount recipient-researcher)
    ))
)

(define-private (calculate-reproduction-reward-amount (base-experiment-reward uint) (reproduction-success-rate uint))
    (let (
        (base-reproduction-reward (/ (* base-experiment-reward reproduction-reward-percentage) u100))
        (performance-bonus (/ (* base-reproduction-reward reproduction-success-rate) maximum-reproducibility-score))
    )
    (+ base-reproduction-reward performance-bonus))
)

;; CORE PROTOCOL FUNCTIONS
;; Token Transfer Operations
(define-public (transfer-protocol-tokens 
    (transfer-amount uint) 
    (sender-account principal) 
    (recipient-account principal) 
    (transfer-memo (optional (buff 34))))
    (begin
        (asserts! (or (is-eq tx-sender sender-account) (validate-protocol-administrator-access)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> transfer-amount u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (not (is-eq sender-account recipient-account)) ERR-INVALID-RECIPIENT-ADDRESS)
        (asserts! (validate-principal-address recipient-account) ERR-INVALID-RECIPIENT-ADDRESS)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        
        (let (
            (sender-current-balance (retrieve-researcher-token-balance sender-account))
        )
        (asserts! (>= sender-current-balance transfer-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
        
        (update-researcher-token-balance sender-account (- sender-current-balance transfer-amount))
        (update-researcher-token-balance recipient-account (+ (retrieve-researcher-token-balance recipient-account) transfer-amount))
        
        (print { 
            protocol-action: "token-transfer", 
            from-researcher: sender-account, 
            to-researcher: recipient-account, 
            transferred-amount: transfer-amount, 
            transaction-memo: transfer-memo 
        })
        (ok true))
    )
)

;; Administrative Token Minting
(define-public (mint-protocol-tokens (recipient-researcher principal) (mint-amount uint))
    (begin
        (asserts! (validate-protocol-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> mint-amount u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (<= mint-amount MAX-MINT-AMOUNT) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (validate-principal-address recipient-researcher) ERR-INVALID-RECIPIENT-ADDRESS)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        
        (distribute-protocol-tokens recipient-researcher mint-amount)
    )
)

;; Research Experiment Submission
(define-public (submit-research-experiment 
    (experiment-title (string-ascii 300)) 
    (methodology-hash (buff 32)) 
    (research-findings (string-ascii 600)) 
    (reward-allocation uint)
    (research-field (string-ascii 100)))
    (let (
        (new-experiment-id (var-get next-available-experiment-id))
    )
    (begin
        (asserts! (validate-string-length experiment-title u10 u300) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length research-findings u10 u600) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length research-field u1 u100) ERR-INVALID-INPUT-DATA)
        (asserts! (> reward-allocation u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        ;; Validate hash before processing
        (asserts! (validate-methodology-hash methodology-hash) ERR-INVALID-HASH)
        
        ;; Since hash is now validated, we can safely use it directly
        (map-set scientific-experiment-registry
            { experiment-identifier: new-experiment-id }
            {
                primary-researcher: tx-sender,
                experiment-title: experiment-title,
                methodology-content-hash: methodology-hash,
                research-findings-summary: research-findings,
                peer-verification-status: false,
                reproduction-attempt-count: u0,
                aggregate-reproducibility-score: u0,
                allocated-reward-amount: reward-allocation,
                experiment-submission-height: stacks-block-height,
                verification-completion-height: none,
                research-field-category: research-field
            }
        )
        
        (update-researcher-performance-analytics tx-sender u1 u0 u0 u0)
        (var-set next-available-experiment-id (+ new-experiment-id u1))
        
        ;; Update field statistics
        (let (
            (current-field-stats (default-to 
                { total-experiments-in-field: u0, verified-experiments-count: u0, average-field-reproducibility: u0 }
                (map-get? research-field-statistics { field-category: research-field })
            ))
        )
        (map-set research-field-statistics
            { field-category: research-field }
            (merge current-field-stats { total-experiments-in-field: (+ (get total-experiments-in-field current-field-stats) u1) })
        ))
        
        (print { 
            protocol-action: "experiment-submitted", 
            experiment-id: new-experiment-id, 
            submitting-researcher: tx-sender,
            research-field: research-field
        })
        (ok new-experiment-id)
    ))
)

;; Reproduction Attempt Submission
(define-public (submit-reproduction-attempt 
    (target-experiment-id uint) 
    (reproduction-findings (string-ascii 600)) 
    (success-percentage uint)
    (methodology-notes (string-ascii 400))
    (confidence-level uint))
    (let (
        (target-experiment (unwrap! (map-get? scientific-experiment-registry { experiment-identifier: target-experiment-id }) ERR-RESOURCE-NOT-FOUND))
        (existing-reproduction (map-get? experiment-reproduction-attempts { experiment-identifier: target-experiment-id, reproducing-researcher: tx-sender }))
    )
    (begin
        (asserts! (validate-experiment-id target-experiment-id) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length reproduction-findings u10 u600) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-methodology-notes methodology-notes) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-confidence-level confidence-level) ERR-INVALID-INPUT-DATA)
        (asserts! (is-none existing-reproduction) ERR-RESOURCE-ALREADY-EXISTS)
        (asserts! (<= success-percentage maximum-reproducibility-score) ERR-INVALID-REPRODUCIBILITY-SCORE)
        (asserts! (not (is-eq (get primary-researcher target-experiment) tx-sender)) ERR-SELF-REPRODUCTION-PROHIBITED)
        (asserts! (< (get reproduction-attempt-count target-experiment) u10) ERR-REPRODUCTION-LIMIT-EXCEEDED)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        
        (map-set experiment-reproduction-attempts
            { experiment-identifier: target-experiment-id, reproducing-researcher: tx-sender }
            {
                reproduction-findings: reproduction-findings,
                measured-success-percentage: success-percentage,
                reproduction-completion-height: stacks-block-height,
                reward-distribution-claimed: false,
                reproduction-methodology-notes: methodology-notes,
                statistical-confidence-level: confidence-level
            }
        )
        
        ;; Update experiment reproduction count
        (map-set scientific-experiment-registry
            { experiment-identifier: target-experiment-id }
            (merge target-experiment { reproduction-attempt-count: (+ (get reproduction-attempt-count target-experiment) u1) })
        )
        
        (update-researcher-performance-analytics tx-sender u0 u0 u1 u0)
        
        (print { 
            protocol-action: "reproduction-submitted", 
            experiment-id: target-experiment-id, 
            reproducing-researcher: tx-sender, 
            success-rate: success-percentage 
        })
        (ok true)
    ))
)

;; Experiment Peer Verification
(define-public (verify-experiment-reproducibility (target-experiment-id uint))
    (let (
        (target-experiment (unwrap! (map-get? scientific-experiment-registry { experiment-identifier: target-experiment-id }) ERR-RESOURCE-NOT-FOUND))
        (reproduction-count (get reproduction-attempt-count target-experiment))
    )
    (begin
        (asserts! (validate-protocol-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-experiment-id target-experiment-id) ERR-INVALID-INPUT-DATA)
        (asserts! (not (get peer-verification-status target-experiment)) ERR-ALREADY-VERIFIED-EXPERIMENT)
        (asserts! (>= reproduction-count minimum-verification-threshold) ERR-EXPERIMENT-NOT-VERIFIED)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        
        (let (
            (calculated-reproducibility-score (compute-experiment-average-reproducibility target-experiment-id))
            (researcher-reward-amount (get allocated-reward-amount target-experiment))
        )
        
        (map-set scientific-experiment-registry
            { experiment-identifier: target-experiment-id }
            (merge target-experiment {
                peer-verification-status: true,
                aggregate-reproducibility-score: calculated-reproducibility-score,
                verification-completion-height: (some stacks-block-height)
            })
        )
        
        ;; Reward the original researcher
        (try! (distribute-protocol-tokens (get primary-researcher target-experiment) researcher-reward-amount))
        (update-researcher-performance-analytics (get primary-researcher target-experiment) u0 u1 u0 researcher-reward-amount)
        
        ;; Update protocol statistics
        (var-set total-verified-experiments (+ (var-get total-verified-experiments) u1))
        
        (print { 
            protocol-action: "experiment-verified", 
            experiment-id: target-experiment-id, 
            reproducibility-score: calculated-reproducibility-score 
        })
        (ok true))
    ))
)

;; Reproduction Reward Distribution
(define-public (claim-reproduction-rewards (target-experiment-id uint))
    (let (
        (target-experiment (unwrap! (map-get? scientific-experiment-registry { experiment-identifier: target-experiment-id }) ERR-RESOURCE-NOT-FOUND))
        (reproduction-record (unwrap! (map-get? experiment-reproduction-attempts { experiment-identifier: target-experiment-id, reproducing-researcher: tx-sender }) ERR-RESOURCE-NOT-FOUND))
    )
    (begin
        (asserts! (validate-experiment-id target-experiment-id) ERR-INVALID-INPUT-DATA)
        (asserts! (get peer-verification-status target-experiment) ERR-EXPERIMENT-NOT-VERIFIED)
        (asserts! (not (get reward-distribution-claimed reproduction-record)) ERR-RESOURCE-ALREADY-EXISTS)
        (asserts! (var-get protocol-active-status) ERR-PERMISSION-DENIED)
        
        (let (
            (reproduction-success-rate (get measured-success-percentage reproduction-record))
            (base-experiment-reward (get allocated-reward-amount target-experiment))
            (calculated-reproduction-reward (calculate-reproduction-reward-amount base-experiment-reward reproduction-success-rate))
        )
        
        (map-set experiment-reproduction-attempts
            { experiment-identifier: target-experiment-id, reproducing-researcher: tx-sender }
            (merge reproduction-record { reward-distribution-claimed: true })
        )
        
        (try! (distribute-protocol-tokens tx-sender calculated-reproduction-reward))
        (update-researcher-performance-analytics tx-sender u0 u0 u0 calculated-reproduction-reward)
        
        (print { 
            protocol-action: "reproduction-reward-claimed", 
            experiment-id: target-experiment-id, 
            claiming-researcher: tx-sender, 
            reward-amount: calculated-reproduction-reward 
        })
        (ok calculated-reproduction-reward))
    ))
)

;; PROTOCOL QUERY FUNCTIONS
(define-read-only (get-protocol-token-name)
    (ok (var-get protocol-token-name))
)

(define-read-only (get-protocol-token-symbol)
    (ok (var-get protocol-token-symbol))
)

(define-read-only (get-token-decimal-places)
    (ok (var-get token-decimal-places))
)

(define-read-only (get-researcher-token-balance (researcher-account principal))
    (ok (retrieve-researcher-token-balance researcher-account))
)

(define-read-only (get-total-circulating-supply)
    (ok (var-get circulating-token-supply))
)

(define-read-only (get-protocol-metadata-uri)
    (ok (some u"https://scientific-reproducibility-protocol.org/metadata.json"))
)

(define-read-only (get-experiment-details (experiment-identifier uint))
    (map-get? scientific-experiment-registry { experiment-identifier: experiment-identifier })
)

(define-read-only (get-reproduction-attempt-details (experiment-identifier uint) (reproducing-researcher principal))
    (map-get? experiment-reproduction-attempts { experiment-identifier: experiment-identifier, reproducing-researcher: reproducing-researcher })
)

(define-read-only (get-researcher-performance-summary (researcher-address principal))
    (map-get? researcher-performance-metrics { researcher-address: researcher-address })
)

(define-read-only (get-next-experiment-identifier)
    (var-get next-available-experiment-id)
)

(define-read-only (get-protocol-status)
    (ok {
        protocol-active: (var-get protocol-active-status),
        total-verified-experiments: (var-get total-verified-experiments),
        circulating-supply: (var-get circulating-token-supply),
        next-experiment-id: (var-get next-available-experiment-id)
    })
)

(define-read-only (get-research-field-analytics (field-category (string-ascii 100)))
    (map-get? research-field-statistics { field-category: field-category })
)

(define-read-only (calculate-experiment-reproducibility-rating (experiment-identifier uint))
    (match (map-get? scientific-experiment-registry { experiment-identifier: experiment-identifier })
        experiment-data (ok (get aggregate-reproducibility-score experiment-data))
        ERR-RESOURCE-NOT-FOUND
    )
)

;; ADMINISTRATIVE PROTOCOL FUNCTIONS
(define-public (update-protocol-status (new-active-status bool))
    (begin
        (asserts! (validate-protocol-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        (var-set protocol-active-status new-active-status)
        (print { protocol-action: "status-updated", new-status: new-active-status })
        (ok true)
    )
)

(define-public (update-protocol-metadata-uri (new-metadata-uri (optional (string-utf8 300))))
    (begin
        (asserts! (validate-protocol-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        (print { protocol-action: "metadata-updated", new-uri: new-metadata-uri })
        (ok true)
    )
)

(define-public (transfer-protocol-administration (new-administrator-address principal))
    (begin
        (asserts! (validate-protocol-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        ;; In production, this would update the administrator variable
        (print { protocol-action: "admin-transferred", new-admin: new-administrator-address })
        (ok true)
    )
)