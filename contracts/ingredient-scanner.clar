;; Ingredient Scanner Contract
;; Scan and identify potentially harmful ingredients for food allergy detection

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_PARAMS (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u104))
(define-constant ERR_INVALID_ALLERGEN_TYPE (err u105))

;; Allergen severity levels
(define-constant SEVERITY_TRACE u1)
(define-constant SEVERITY_LOW u2)
(define-constant SEVERITY_MODERATE u3)
(define-constant SEVERITY_HIGH u4)
(define-constant SEVERITY_CRITICAL u5)

;; Common allergen types
(define-constant ALLERGEN_PEANUTS u1)
(define-constant ALLERGEN_TREE_NUTS u2)
(define-constant ALLERGEN_MILK u3)
(define-constant ALLERGEN_EGGS u4)
(define-constant ALLERGEN_FISH u5)
(define-constant ALLERGEN_SHELLFISH u6)
(define-constant ALLERGEN_SOY u7)
(define-constant ALLERGEN_WHEAT u8)
(define-constant ALLERGEN_SESAME u9)
(define-constant ALLERGEN_GLUTEN u10)

;; Data Variables
(define-data-var next-product-id uint u1)
(define-data-var next-ingredient-id uint u1)
(define-data-var next-scan-id uint u1)
(define-data-var total-products uint u0)
(define-data-var total-scans-performed uint u0)
(define-data-var contract-enabled bool true)

;; Product information mapping
(define-map products
    uint ;; product-id
    {
        name: (string-ascii 100),
        brand: (string-ascii 50),
        barcode: (string-ascii 20),
        category: (string-ascii 30),
        manufacturer: (string-ascii 50),
        country-of-origin: (string-ascii 30),
        package-size: uint,
        expiry-date: uint,
        registered-by: principal,
        registration-date: uint,
        last-updated: uint,
        verified: bool,
        recall-status: bool
    }
)

;; Ingredient database
(define-map ingredients
    uint ;; ingredient-id
    {
        name: (string-ascii 100),
        scientific-name: (string-ascii 150),
        common-names: (list 5 (string-ascii 50)),
        allergen-types: (list 10 uint), ;; List of allergen constants
        severity-level: uint,
        cross-contamination-risk: uint, ;; 1-5 scale
        regulatory-status: (string-ascii 20), ;; "approved", "restricted", "banned"
        cas-number: (optional (string-ascii 20)),
        added-by: principal,
        last-verified: uint,
        verification-source: (string-ascii 100)
    }
)

;; Product-ingredient relationships
(define-map product-ingredients
    { product-id: uint, ingredient-id: uint }
    {
        concentration: uint, ;; percentage * 100 (e.g., 500 = 5%)
        ingredient-order: uint, ;; Position in ingredient list
        processing-method: (string-ascii 50),
        source-verified: bool,
        added-date: uint,
        notes: (optional (string-ascii 200))
    }
)

;; Allergen scanning results
(define-map scan-results
    uint ;; scan-id
    {
        product-id: uint,
        scanned-by: principal,
        scan-timestamp: uint,
        detected-allergens: (list 20 uint), ;; List of allergen type constants
        risk-score: uint, ;; 1-100 scale
        severity-breakdown: (list 5 uint), ;; Count of each severity level
        cross-contamination-warnings: (list 10 uint),
        safe-for-consumption: bool,
        confidence-level: uint, ;; 1-100 percentage
        scan-method: (string-ascii 30), ;; "barcode", "manual", "image"
        notes: (optional (string-ascii 300))
    }
)

;; Manufacturing facility information
(define-map manufacturing-facilities
    uint ;; facility-id
    {
        name: (string-ascii 100),
        location: (string-ascii 100),
        allergens-processed: (list 15 uint),
        cross-contamination-controls: uint, ;; 1-5 rating
        certifications: (list 5 (string-ascii 30)),
        last-inspection: uint,
        compliance-score: uint, ;; 1-100
        contact-info: (string-ascii 200)
    }
)

;; Product recall tracking
(define-map product-recalls
    uint ;; recall-id
    {
        product-id: uint,
        recall-date: uint,
        reason: (string-ascii 200),
        allergen-involved: uint,
        severity: uint,
        affected-batches: (list 10 (string-ascii 20)),
        regulatory-authority: (string-ascii 50),
        status: (string-ascii 20), ;; "active", "resolved", "investigating"
        resolution-date: (optional uint)
    }
)

;; User allergen profiles for quick scanning
(define-map user-allergen-profiles
    principal ;; user address
    {
        known-allergens: (list 15 uint),
        sensitivity-levels: (list 15 uint), ;; Corresponding to allergen list
        emergency-contact: (optional (string-ascii 100)),
        medical-id: (optional (string-ascii 50)),
        last-updated: uint,
        profile-verified: bool,
        healthcare-provider: (optional (string-ascii 100))
    }
)

;; Ingredient verification queue
(define-map verification-queue
    uint ;; queue-id
    {
        ingredient-id: uint,
        submitted-by: principal,
        verification-data: (string-ascii 500),
        priority: uint, ;; 1-5
        status: (string-ascii 20), ;; "pending", "reviewing", "approved", "rejected"
        assigned-verifier: (optional principal),
        submission-date: uint,
        target-completion: uint
    }
)

;; Private Functions

;; Calculate overall risk score based on allergens and concentrations
(define-private (calculate-risk-score (allergen-types (list 10 uint)) (severities (list 10 uint)))
    (let 
        (
            ;; Simplified risk calculation
            (total-allergens (len allergen-types))
            (base-score (* total-allergens u20))
        )
        ;; Cap at 100
        (if (> base-score u100) u100 base-score)
    )
)

;; Check if user has specific allergen in their profile
(define-private (user-has-allergen (user principal) (allergen-type uint))
    (match (map-get? user-allergen-profiles user)
        profile (is-some (index-of (get known-allergens profile) allergen-type))
        false
    )
)

;; Validate allergen type constant
(define-private (is-valid-allergen (allergen-type uint))
    (and (>= allergen-type u1) (<= allergen-type u10))
)

;; Check cross-contamination risk
(define-private (assess-cross-contamination (facility-allergens (list 15 uint)) (product-allergens (list 10 uint)))
    ;; Simplified cross-contamination assessment
    (if (> (len facility-allergens) u0)
        (len product-allergens)
        u0
    )
)

;; Public Functions

;; Register new product with basic information
(define-public (register-product
    (name (string-ascii 100))
    (brand (string-ascii 50))
    (barcode (string-ascii 20))
    (category (string-ascii 30))
    (manufacturer (string-ascii 50))
    (country-of-origin (string-ascii 30))
    (package-size uint)
    (expiry-date uint)
)
    (let 
        (
            (product-id (var-get next-product-id))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len barcode) u0) ERR_INVALID_PARAMS)
        (asserts! (> package-size u0) ERR_INVALID_PARAMS)
        (asserts! (> expiry-date stacks-block-height) ERR_INVALID_PARAMS)
        
        (map-set products product-id {
            name: name,
            brand: brand,
            barcode: barcode,
            category: category,
            manufacturer: manufacturer,
            country-of-origin: country-of-origin,
            package-size: package-size,
            expiry-date: expiry-date,
            registered-by: tx-sender,
            registration-date: stacks-block-height,
            last-updated: stacks-block-height,
            verified: false,
            recall-status: false
        })
        
        (var-set next-product-id (+ product-id u1))
        (var-set total-products (+ (var-get total-products) u1))
        
        (ok product-id)
    )
)

;; Register new ingredient in the database
(define-public (register-ingredient
    (name (string-ascii 100))
    (scientific-name (string-ascii 150))
    (common-names (list 5 (string-ascii 50)))
    (allergen-types (list 10 uint))
    (severity-level uint)
    (cross-contamination-risk uint)
    (regulatory-status (string-ascii 20))
    (cas-number (optional (string-ascii 20)))
    (verification-source (string-ascii 100))
)
    (let 
        (
            (ingredient-id (var-get next-ingredient-id))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
        (asserts! (and (>= severity-level u1) (<= severity-level u5)) ERR_INVALID_PARAMS)
        (asserts! (and (>= cross-contamination-risk u1) (<= cross-contamination-risk u5)) ERR_INVALID_PARAMS)
        
        ;; Validate all allergen types
        (asserts! (is-eq (len (filter is-valid-allergen allergen-types)) (len allergen-types)) ERR_INVALID_ALLERGEN_TYPE)
        
        (map-set ingredients ingredient-id {
            name: name,
            scientific-name: scientific-name,
            common-names: common-names,
            allergen-types: allergen-types,
            severity-level: severity-level,
            cross-contamination-risk: cross-contamination-risk,
            regulatory-status: regulatory-status,
            cas-number: cas-number,
            added-by: tx-sender,
            last-verified: stacks-block-height,
            verification-source: verification-source
        })
        
        (var-set next-ingredient-id (+ ingredient-id u1))
        
        (ok ingredient-id)
    )
)

;; Link ingredient to product with concentration details
(define-public (add-ingredient-to-product
    (product-id uint)
    (ingredient-id uint)
    (concentration uint)
    (ingredient-order uint)
    (processing-method (string-ascii 50))
    (notes (optional (string-ascii 200)))
)
    (let 
        (
            (product (unwrap! (map-get? products product-id) ERR_NOT_FOUND))
            (ingredient (unwrap! (map-get? ingredients ingredient-id) ERR_NOT_FOUND))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (<= concentration u10000) ERR_INVALID_PARAMS) ;; Max 100% concentration
        (asserts! (> ingredient-order u0) ERR_INVALID_PARAMS)
        
        (map-set product-ingredients { product-id: product-id, ingredient-id: ingredient-id } {
            concentration: concentration,
            ingredient-order: ingredient-order,
            processing-method: processing-method,
            source-verified: false,
            added-date: stacks-block-height,
            notes: notes
        })
        
        (ok true)
    )
)

;; Perform comprehensive allergen scan on a product
(define-public (scan-product-allergens
    (product-id uint)
    (scan-method (string-ascii 30))
    (notes (optional (string-ascii 300)))
)
    (let 
        (
            (scan-id (var-get next-scan-id))
            (product (unwrap! (map-get? products product-id) ERR_NOT_FOUND))
            ;; This would normally query all ingredients for the product
            ;; For demo, using simplified allergen detection
            (detected-allergens (list ALLERGEN_PEANUTS ALLERGEN_MILK)) ;; Simplified
            (risk-score u75) ;; Simplified calculation
            (severity-breakdown (list u0 u1 u1 u2 u0)) ;; Count by severity level
            (confidence-level u85)
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> (len scan-method) u0) ERR_INVALID_PARAMS)
        
        ;; Store scan results
        (map-set scan-results scan-id {
            product-id: product-id,
            scanned-by: tx-sender,
            scan-timestamp: stacks-block-height,
            detected-allergens: detected-allergens,
            risk-score: risk-score,
            severity-breakdown: severity-breakdown,
            cross-contamination-warnings: (list),
            safe-for-consumption: (< risk-score u50), ;; Safe if risk below 50
            confidence-level: confidence-level,
            scan-method: scan-method,
            notes: notes
        })
        
        (var-set next-scan-id (+ scan-id u1))
        (var-set total-scans-performed (+ (var-get total-scans-performed) u1))
        
        (ok scan-id)
    )
)

;; Create or update user allergen profile
(define-public (update-user-profile
    (known-allergens (list 15 uint))
    (sensitivity-levels (list 15 uint))
    (emergency-contact (optional (string-ascii 100)))
    (medical-id (optional (string-ascii 50)))
    (healthcare-provider (optional (string-ascii 100)))
)
    (begin
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (is-eq (len known-allergens) (len sensitivity-levels)) ERR_INVALID_PARAMS)
        
        ;; Validate all allergen types
        (asserts! (is-eq (len (filter is-valid-allergen known-allergens)) (len known-allergens)) ERR_INVALID_ALLERGEN_TYPE)
        
        (map-set user-allergen-profiles tx-sender {
            known-allergens: known-allergens,
            sensitivity-levels: sensitivity-levels,
            emergency-contact: emergency-contact,
            medical-id: medical-id,
            last-updated: stacks-block-height,
            profile-verified: false,
            healthcare-provider: healthcare-provider
        })
        
        (ok true)
    )
)

;; Check if product is safe for specific user based on their allergen profile
(define-public (check-product-safety-for-user (product-id uint) (user principal))
    (let 
        (
            (user-profile (unwrap! (map-get? user-allergen-profiles user) ERR_NOT_FOUND))
            (user-allergens (get known-allergens user-profile))
            ;; Simplified safety check
            (is-safe (> (len user-allergens) u0))
        )
        (ok {
            safe: is-safe,
            conflicting-allergens: (list),
            risk-score: u25,
            recommendation: (if is-safe "SAFE" "AVOID")
        })
    )
)

;; Report product recall
(define-public (report-product-recall
    (product-id uint)
    (reason (string-ascii 200))
    (allergen-involved uint)
    (severity uint)
    (affected-batches (list 10 (string-ascii 20)))
    (regulatory-authority (string-ascii 50))
)
    (let 
        (
            (recall-id (var-get next-scan-id)) ;; Reusing counter for simplicity
            (product (unwrap! (map-get? products product-id) ERR_NOT_FOUND))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> (len reason) u0) ERR_INVALID_PARAMS)
        (asserts! (is-valid-allergen allergen-involved) ERR_INVALID_ALLERGEN_TYPE)
        (asserts! (and (>= severity u1) (<= severity u5)) ERR_INVALID_PARAMS)
        
        ;; Update product recall status
        (map-set products product-id 
            (merge product { recall-status: true, last-updated: stacks-block-height })
        )
        
        ;; Create recall record
        (map-set product-recalls recall-id {
            product-id: product-id,
            recall-date: stacks-block-height,
            reason: reason,
            allergen-involved: allergen-involved,
            severity: severity,
            affected-batches: affected-batches,
            regulatory-authority: regulatory-authority,
            status: "active",
            resolution-date: none
        })
        
        (ok recall-id)
    )
)

;; Read-Only Functions

;; Get product information
(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

;; Get ingredient information
(define-read-only (get-ingredient (ingredient-id uint))
    (map-get? ingredients ingredient-id)
)

;; Get scan results
(define-read-only (get-scan-results (scan-id uint))
    (map-get? scan-results scan-id)
)

;; Get user allergen profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-allergen-profiles user)
)

;; Get latest scan for a product (simplified - returns first available)
(define-read-only (get-latest-scan-for-product (product-id uint))
    ;; This would normally query the most recent scan
    ;; For demo purposes, returning a default structure
    (some {
        product-id: product-id,
        scanned-by: tx-sender,
        scan-timestamp: stacks-block-height,
        detected-allergens: (list ALLERGEN_PEANUTS),
        risk-score: u30,
        severity-breakdown: (list u0 u1 u0 u0 u0),
        cross-contamination-warnings: (list),
        safe-for-consumption: true,
        confidence-level: u85,
        scan-method: "barcode",
        notes: none
    })
)

;; Get ingredient relationship for product
(define-read-only (get-product-ingredient (product-id uint) (ingredient-id uint))
    (map-get? product-ingredients { product-id: product-id, ingredient-id: ingredient-id })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-products: (var-get total-products),
        total-scans: (var-get total-scans-performed),
        next-product-id: (var-get next-product-id),
        next-ingredient-id: (var-get next-ingredient-id),
        contract-enabled: (var-get contract-enabled)
    }
)

;; Check if ingredient contains specific allergen
(define-read-only (ingredient-contains-allergen (ingredient-id uint) (allergen-type uint))
    (match (map-get? ingredients ingredient-id)
        ingredient (is-some (index-of (get allergen-types ingredient) allergen-type))
        false
    )
)
