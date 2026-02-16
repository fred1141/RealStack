;; RealStack Oracle Network
;; A decentralized oracle system for bringing real-world data to Stacks smart contracts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-oracle (err u101))
(define-constant err-invalid-price (err u102))
(define-constant err-stale-data (err u103))
(define-constant err-oracle-exists (err u104))
(define-constant err-oracle-not-found (err u105))
(define-constant err-invalid-heartbeat (err u106))

;; Data Variables
(define-data-var oracle-count uint u0)
(define-data-var default-heartbeat uint u3600) ;; 1 hour in seconds

;; Data Maps
;; Track authorized oracles
(define-map oracles 
    principal 
    {
        active: bool,
        submissions: uint,
        last-update: uint
    }
)

;; Store price feeds for different assets
(define-map price-feeds
    {asset: (string-ascii 10)}
    {
        price: uint,
        decimals: uint,
        timestamp: uint,
        oracle: principal,
        heartbeat: uint
    }
)

;; Store aggregated data from multiple oracles
(define-map oracle-submissions
    {asset: (string-ascii 10), oracle: principal}
    {
        price: uint,
        timestamp: uint
    }
)

;; Private Functions
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-oracle (oracle principal))
    (match (map-get? oracles oracle)
        oracle-data (get active oracle-data)
        false
    )
)

;; Read-only Functions
(define-read-only (get-price (asset (string-ascii 10)))
    (ok (map-get? price-feeds {asset: asset}))
)

(define-read-only (get-latest-price (asset (string-ascii 10)))
    (match (map-get? price-feeds {asset: asset})
        feed-data (ok (get price feed-data))
        (err err-invalid-price)
    )
)

(define-read-only (is-price-fresh (asset (string-ascii 10)))
    (match (map-get? price-feeds {asset: asset})
        feed-data 
            (let ((time-diff (- block-height (get timestamp feed-data)))
                  (heartbeat (get heartbeat feed-data)))
                (ok (<= time-diff heartbeat))
            )
        (err err-invalid-price)
    )
)

(define-read-only (get-oracle-info (oracle principal))
    (ok (map-get? oracles oracle))
)

(define-read-only (get-oracle-count)
    (ok (var-get oracle-count))
)

(define-read-only (get-oracle-submission (asset (string-ascii 10)) (oracle principal))
    (ok (map-get? oracle-submissions {asset: asset, oracle: oracle}))
)

;; Public Functions - Oracle Management
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles oracle)) err-oracle-exists)
        (map-set oracles oracle {
            active: true,
            submissions: u0,
            last-update: block-height
        })
        (var-set oracle-count (+ (var-get oracle-count) u1))
        (ok true)
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-some (map-get? oracles oracle)) err-oracle-not-found)
        (map-set oracles oracle {
            active: false,
            submissions: u0,
            last-update: block-height
        })
        (var-set oracle-count (- (var-get oracle-count) u1))
        (ok true)
    )
)

;; Public Functions - Data Submission
(define-public (submit-price 
    (asset (string-ascii 10))
    (price uint)
    (decimals uint))
    (let (
        (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-oracle))
    )
        (asserts! (get active oracle-data) err-not-oracle)
        (asserts! (> price u0) err-invalid-price)
        
        ;; Update oracle submission
        (map-set oracle-submissions
            {asset: asset, oracle: tx-sender}
            {
                price: price,
                timestamp: block-height
            }
        )
        
        ;; Update main price feed
        (map-set price-feeds
            {asset: asset}
            {
                price: price,
                decimals: decimals,
                timestamp: block-height,
                oracle: tx-sender,
                heartbeat: (var-get default-heartbeat)
            }
        )
        
        ;; Update oracle stats
        (map-set oracles tx-sender
            (merge oracle-data {
                submissions: (+ (get submissions oracle-data) u1),
                last-update: block-height
            })
        )
        
        (ok true)
    )
)

(define-public (submit-batch-prices
    (asset (string-ascii 10))
    (price uint)
    (decimals uint)
    (heartbeat uint))
    (let (
        (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-oracle))
    )
        (asserts! (get active oracle-data) err-not-oracle)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (> heartbeat u0) err-invalid-heartbeat)
        
        ;; Update with custom heartbeat
        (map-set price-feeds
            {asset: asset}
            {
                price: price,
                decimals: decimals,
                timestamp: block-height,
                oracle: tx-sender,
                heartbeat: heartbeat
            }
        )
        
        (map-set oracle-submissions
            {asset: asset, oracle: tx-sender}
            {
                price: price,
                timestamp: block-height
            }
        )
        
        (map-set oracles tx-sender
            (merge oracle-data {
                submissions: (+ (get submissions oracle-data) u1),
                last-update: block-height
            })
        )
        
        (ok true)
    )
)

;; Public Functions - Configuration
(define-public (set-default-heartbeat (new-heartbeat uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (> new-heartbeat u0) err-invalid-heartbeat)
        (var-set default-heartbeat new-heartbeat)
        (ok true)
    )
)

;; Initialize contract with deployer as first oracle
(map-set oracles contract-owner {
    active: true,
    submissions: u0,
    last-update: block-height
})
(var-set oracle-count u1)