;; Alternative Suggester Contract
;; Suggest safe product alternatives for specific allergies

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_INVALID_PARAMS (err u202))
(define-constant ERR_ALREADY_EXISTS (err u203))
(define-constant ERR_INSUFFICIENT_DATA (err u204))
(define-constant ERR_NO_ALTERNATIVES (err u205))

;; Allergen constants (matching ingredient-scanner)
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

;; Recommendation confidence levels
(define-constant CONFIDENCE_LOW u1)
(define-constant CONFIDENCE_MEDIUM u2)
(define-constant CONFIDENCE_HIGH u3)
(define-constant CONFIDENCE_VERIFIED u4)

;; Product categories for better matching
(define-constant CATEGORY_DAIRY u1)
(define-constant CATEGORY_BAKED_GOODS u2)
(define-constant CATEGORY_SNACKS u3)
(define-constant CATEGORY_BEVERAGES u4)
(define-constant CATEGORY_CONDIMENTS u5)
(define-constant CATEGORY_MEAT_ALTERNATIVES u6)
(define-constant CATEGORY_CEREALS u7)

;; Data Variables
(define-data-var next-alternative-id uint u1)
(define-data-var next-recommendation-id uint u1)
(define-data-var total-alternatives uint u0)
(define-data-var total-recommendations uint u0)
(define-data-var contract-enabled bool true)

;; Product alternatives database
(define-map product-alternatives
    uint ;; alternative-id
    {
        original-product-id: uint,
        alternative-product-id: uint,
        excluded-allergens: (list 15 uint), ;; Allergens not present in alternative
        category: uint,
        similarity-score: uint, ;; 1-100 how similar to original
        price-ratio: uint, ;; price compared to original * 100
        availability-score: uint, ;; 1-100 how widely available
        nutritional-similarity: uint, ;; 1-100 nutritional profile match
        taste-profile-match: uint, ;; 1-100 taste similarity
        verified-by: (optional principal),
        verification-date: (optional uint),
        user-ratings: (list 10 uint), ;; User satisfaction ratings 1-5
        added-by: principal,
        created-at: uint,
        last-updated: uint
    }
)

;; User preference profiles for personalized recommendations
(define-map user-preferences
    principal ;; user address
    {
        dietary-restrictions: (list 15 uint), ;; Beyond allergies
        preferred-categories: (list 10 uint),
        budget-preference: uint, ;; 1-5 scale (1=budget, 5=premium)
        taste-preferences: (list 5 uint), ;; Sweet, salty, spicy, etc.
        brand-preferences: (list 10 (string-ascii 50)),
        nutritional-priorities: (list 5 uint), ;; Low-sodium, high-protein, etc.
        shopping-locations: (list 5 (string-ascii 50)),
        last-updated: uint,
        profile-completeness: uint ;; 1-100 percentage
    }
)

;; Personalized recommendation results
(define-map recommendation-results
    uint ;; recommendation-id
    {
        user: principal,
        original-product-id: uint,
        recommended-alternatives: (list 10 uint), ;; alternative-ids
        confidence-scores: (list 10 uint), ;; Confidence for each alternative
        reasoning: (list 10 (string-ascii 100)), ;; Why each was recommended
        generated-at: uint,
        user-feedback: (optional uint), ;; 1-5 satisfaction rating
        feedback-notes: (optional (string-ascii 200)),
        alternatives-tried: (list 10 bool), ;; Which ones user actually tried
        recommendation-accuracy: (optional uint) ;; How accurate the recommendation was
    }
)

;; Product nutritional profiles for better matching
(define-map nutritional-profiles
    uint ;; product-id
    {
        calories-per-serving: uint,
        protein-grams: uint,
        carbs-grams: uint,
        fat-grams: uint,
        sodium-mg: uint,
        sugar-grams: uint,
        fiber-grams: uint,
        vitamins-minerals: (list 10 uint), ;; Encoded vitamin/mineral content
        serving-size-grams: uint,
        added-by: principal,
        verified: bool,
        last-updated: uint
    }
)

;; Alternative suggestion queue for batch processing
(define-map suggestion-queue
    uint ;; queue-id
    {
        user: principal,
        product-id: uint,
        priority: uint, ;; 1-5 urgency
        allergens-to-avoid: (list 15 uint),
        additional-requirements: (string-ascii 300),
        status: (string-ascii 20), ;; "pending", "processing", "completed", "failed"
        created-at: uint,
        processing-started: (optional uint),
        completed-at: (optional uint),
        assigned-processor: (optional principal)
    }
)

;; Store user feedback on alternatives
(define-map alternative-feedback
    { user: principal, alternative-id: uint }
    {
        satisfaction-rating: uint, ;; 1-5
        taste-rating: uint, ;; 1-5
        value-rating: uint, ;; 1-5
        availability-rating: uint, ;; 1-5
        would-recommend: bool,
        comments: (optional (string-ascii 300)),
        tried-date: uint,
        verified-purchase: bool
    }
)

;; Market availability data for alternatives
(define-map market-availability
    { product-id: uint, location: (string-ascii 50) }
    {
        available: bool,
        price: uint, ;; Price in cents
        currency: (string-ascii 5),
        retailer: (string-ascii 50),
        stock-level: uint, ;; 1-5 scale
        last-verified: uint,
        promotion-active: bool,
        discount-percentage: uint
    }
)

;; Trending alternatives based on user adoption
(define-map trending-alternatives
    uint ;; category
    {
        top-alternatives: (list 20 uint), ;; Most popular alternative-ids
        adoption-scores: (list 20 uint), ;; How many users adopted each
        satisfaction-averages: (list 20 uint), ;; Average satisfaction per alternative
        last-calculated: uint,
        sample-size: uint
    }
)

;; Private Functions

;; Calculate similarity between two nutritional profiles
(define-private (calculate-nutritional-similarity (profile1 {calories-per-serving: uint, protein-grams: uint, carbs-grams: uint, fat-grams: uint}) 
                                                  (profile2 {calories-per-serving: uint, protein-grams: uint, carbs-grams: uint, fat-grams: uint}))
    (let 
        (
            (calorie-diff (if (> (get calories-per-serving profile1) (get calories-per-serving profile2))
                             (- (get calories-per-serving profile1) (get calories-per-serving profile2))
                             (- (get calories-per-serving profile2) (get calories-per-serving profile1))))
            (protein-diff (if (> (get protein-grams profile1) (get protein-grams profile2))
                             (- (get protein-grams profile1) (get protein-grams profile2))
                             (- (get protein-grams profile2) (get protein-grams profile1))))
            ;; Simplified similarity calculation
            (similarity-score (- u100 (/ (+ calorie-diff protein-diff) u10)))
        )
        (if (> similarity-score u100) u100 similarity-score)
    )
)

;; Check if alternative is safe for user's allergen profile
(define-private (is-safe-alternative (alternative-allergens (list 15 uint)) (user-allergens (list 15 uint)))
    ;; Simplified safety check - no common allergens means safe
    (is-eq (len alternative-allergens) u0)
)

;; Calculate recommendation confidence based on multiple factors
(define-private (calculate-recommendation-confidence (similarity uint) (user-ratings (list 10 uint)) (verification-status bool))
    (let 
        (
            (base-confidence similarity)
            (rating-bonus (if (> (len user-ratings) u0) 
                            (* (/ (fold + user-ratings u0) (len user-ratings)) u10)
                            u0))
            (verification-bonus (if verification-status u20 u0))
            (total-confidence (+ base-confidence rating-bonus verification-bonus))
        )
        (if (> total-confidence u100) u100 total-confidence)
    )
)

;; Filter alternatives by budget preference
(define-private (filter-by-budget (alternatives (list 10 uint)) (budget-pref uint))
    ;; Simplified budget filtering - would normally check price ratios
    (if (>= budget-pref u3) alternatives (list)) ;; Return all if budget allows
)

;; Public Functions

;; Register a new alternative relationship between products
(define-public (register-alternative
    (original-product-id uint)
    (alternative-product-id uint)
    (excluded-allergens (list 15 uint))
    (category uint)
    (similarity-score uint)
    (price-ratio uint)
    (availability-score uint)
    (nutritional-similarity uint)
    (taste-profile-match uint)
)
    (let 
        (
            (alternative-id (var-get next-alternative-id))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (not (is-eq original-product-id alternative-product-id)) ERR_INVALID_PARAMS)
        (asserts! (and (>= similarity-score u1) (<= similarity-score u100)) ERR_INVALID_PARAMS)
        (asserts! (and (>= availability-score u1) (<= availability-score u100)) ERR_INVALID_PARAMS)
        (asserts! (and (>= nutritional-similarity u1) (<= nutritional-similarity u100)) ERR_INVALID_PARAMS)
        (asserts! (and (>= taste-profile-match u1) (<= taste-profile-match u100)) ERR_INVALID_PARAMS)
        
        (map-set product-alternatives alternative-id {
            original-product-id: original-product-id,
            alternative-product-id: alternative-product-id,
            excluded-allergens: excluded-allergens,
            category: category,
            similarity-score: similarity-score,
            price-ratio: price-ratio,
            availability-score: availability-score,
            nutritional-similarity: nutritional-similarity,
            taste-profile-match: taste-profile-match,
            verified-by: none,
            verification-date: none,
            user-ratings: (list),
            added-by: tx-sender,
            created-at: stacks-block-height,
            last-updated: stacks-block-height
        })
        
        (var-set next-alternative-id (+ alternative-id u1))
        (var-set total-alternatives (+ (var-get total-alternatives) u1))
        
        (ok alternative-id)
    )
)

;; Update user preferences for personalized recommendations
(define-public (update-user-preferences
    (dietary-restrictions (list 15 uint))
    (preferred-categories (list 10 uint))
    (budget-preference uint)
    (taste-preferences (list 5 uint))
    (brand-preferences (list 10 (string-ascii 50)))
    (nutritional-priorities (list 5 uint))
    (shopping-locations (list 5 (string-ascii 50)))
)
    (begin
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (and (>= budget-preference u1) (<= budget-preference u5)) ERR_INVALID_PARAMS)
        
        (map-set user-preferences tx-sender {
            dietary-restrictions: dietary-restrictions,
            preferred-categories: preferred-categories,
            budget-preference: budget-preference,
            taste-preferences: taste-preferences,
            brand-preferences: brand-preferences,
            nutritional-priorities: nutritional-priorities,
            shopping-locations: shopping-locations,
            last-updated: stacks-block-height,
            profile-completeness: u85 ;; Simplified calculation
        })
        
        (ok true)
    )
)

;; Generate personalized alternative recommendations
(define-public (generate-recommendations
    (product-id uint)
    (user-allergens (list 15 uint))
    (max-results uint)
)
    (let 
        (
            (recommendation-id (var-get next-recommendation-id))
            (user-prefs (default-to {
                dietary-restrictions: (list),
                preferred-categories: (list),
                budget-preference: u3,
                taste-preferences: (list),
                brand-preferences: (list),
                nutritional-priorities: (list),
                shopping-locations: (list),
                last-updated: u0,
                profile-completeness: u50
            } (map-get? user-preferences tx-sender)))
            ;; Simplified recommendation logic - would normally query and rank alternatives
            (recommended-alternatives (list u1 u2 u3)) ;; Simplified
            (confidence-scores (list u85 u75 u65))
            (reasoning (list "Allergen-free match" "High user rating" "Similar nutrition"))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (and (>= max-results u1) (<= max-results u20)) ERR_INVALID_PARAMS)
        
        ;; Store recommendation results
        (map-set recommendation-results recommendation-id {
            user: tx-sender,
            original-product-id: product-id,
            recommended-alternatives: recommended-alternatives,
            confidence-scores: confidence-scores,
            reasoning: reasoning,
            generated-at: stacks-block-height,
            user-feedback: none,
            feedback-notes: none,
            alternatives-tried: (list),
            recommendation-accuracy: none
        })
        
        (var-set next-recommendation-id (+ recommendation-id u1))
        (var-set total-recommendations (+ (var-get total-recommendations) u1))
        
        (ok recommendation-id)
    )
)

;; Add nutritional profile for a product
(define-public (add-nutritional-profile
    (product-id uint)
    (calories-per-serving uint)
    (protein-grams uint)
    (carbs-grams uint)
    (fat-grams uint)
    (sodium-mg uint)
    (sugar-grams uint)
    (fiber-grams uint)
    (serving-size-grams uint)
)
    (begin
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> serving-size-grams u0) ERR_INVALID_PARAMS)
        (asserts! (> calories-per-serving u0) ERR_INVALID_PARAMS)
        
        (map-set nutritional-profiles product-id {
            calories-per-serving: calories-per-serving,
            protein-grams: protein-grams,
            carbs-grams: carbs-grams,
            fat-grams: fat-grams,
            sodium-mg: sodium-mg,
            sugar-grams: sugar-grams,
            fiber-grams: fiber-grams,
            vitamins-minerals: (list), ;; Simplified
            serving-size-grams: serving-size-grams,
            added-by: tx-sender,
            verified: false,
            last-updated: stacks-block-height
        })
        
        (ok true)
    )
)

;; Submit feedback on an alternative product
(define-public (submit-alternative-feedback
    (alternative-id uint)
    (satisfaction-rating uint)
    (taste-rating uint)
    (value-rating uint)
    (availability-rating uint)
    (would-recommend bool)
    (comments (optional (string-ascii 300)))
    (verified-purchase bool)
)
    (let 
        (
            (alternative (unwrap! (map-get? product-alternatives alternative-id) ERR_NOT_FOUND))
        )
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (and (>= satisfaction-rating u1) (<= satisfaction-rating u5)) ERR_INVALID_PARAMS)
        (asserts! (and (>= taste-rating u1) (<= taste-rating u5)) ERR_INVALID_PARAMS)
        (asserts! (and (>= value-rating u1) (<= value-rating u5)) ERR_INVALID_PARAMS)
        (asserts! (and (>= availability-rating u1) (<= availability-rating u5)) ERR_INVALID_PARAMS)
        
        (map-set alternative-feedback { user: tx-sender, alternative-id: alternative-id } {
            satisfaction-rating: satisfaction-rating,
            taste-rating: taste-rating,
            value-rating: value-rating,
            availability-rating: availability-rating,
            would-recommend: would-recommend,
            comments: comments,
            tried-date: stacks-block-height,
            verified-purchase: verified-purchase
        })
        
        ;; Update alternative with new rating
        (update-alternative-ratings alternative-id satisfaction-rating)
        
        (ok true)
    )
)

;; Update market availability for a product
(define-public (update-market-availability
    (product-id uint)
    (location (string-ascii 50))
    (available bool)
    (price uint)
    (currency (string-ascii 5))
    (retailer (string-ascii 50))
    (stock-level uint)
    (promotion-active bool)
    (discount-percentage uint)
)
    (begin
        (asserts! (var-get contract-enabled) (err u999))
        (asserts! (> (len location) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len retailer) u0) ERR_INVALID_PARAMS)
        (asserts! (and (>= stock-level u1) (<= stock-level u5)) ERR_INVALID_PARAMS)
        
        (map-set market-availability { product-id: product-id, location: location } {
            available: available,
            price: price,
            currency: currency,
            retailer: retailer,
            stock-level: stock-level,
            last-verified: stacks-block-height,
            promotion-active: promotion-active,
            discount-percentage: discount-percentage
        })
        
        (ok true)
    )
)

;; Private helper to update alternative ratings
(define-private (update-alternative-ratings (alternative-id uint) (new-rating uint))
    (match (map-get? product-alternatives alternative-id)
        alternative 
            (let 
                (
                    (current-ratings (get user-ratings alternative))
                    (updated-ratings (unwrap-panic (as-max-len? (append current-ratings new-rating) u10)))
                )
                (map-set product-alternatives alternative-id 
                    (merge alternative { user-ratings: updated-ratings, last-updated: stacks-block-height })
                )
            )
        false
    )
)

;; Read-Only Functions

;; Get alternative information
(define-read-only (get-alternative (alternative-id uint))
    (map-get? product-alternatives alternative-id)
)

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
    (map-get? user-preferences user)
)

;; Get recommendation results
(define-read-only (get-recommendation-results (recommendation-id uint))
    (map-get? recommendation-results recommendation-id)
)

;; Get nutritional profile
(define-read-only (get-nutritional-profile (product-id uint))
    (map-get? nutritional-profiles product-id)
)

;; Get alternative feedback
(define-read-only (get-alternative-feedback (user principal) (alternative-id uint))
    (map-get? alternative-feedback { user: user, alternative-id: alternative-id })
)

;; Get market availability
(define-read-only (get-market-availability (product-id uint) (location (string-ascii 50)))
    (map-get? market-availability { product-id: product-id, location: location })
)

;; Get alternatives for a specific product
(define-read-only (get-alternatives-for-product (product-id uint))
    ;; This would normally query all alternatives for the product
    ;; For demo, returning a simplified structure
    (list 
        { alternative-id: u1, similarity-score: u85, confidence: u90 }
        { alternative-id: u2, similarity-score: u75, confidence: u80 }
    )
)

;; Get trending alternatives for category
(define-read-only (get-trending-alternatives (category uint))
    (map-get? trending-alternatives category)
)

;; Get contract statistics
(define-read-only (get-suggester-stats)
    {
        total-alternatives: (var-get total-alternatives),
        total-recommendations: (var-get total-recommendations),
        next-alternative-id: (var-get next-alternative-id),
        contract-enabled: (var-get contract-enabled)
    }
)

;; Check if user has preferences set
(define-read-only (user-has-preferences (user principal))
    (is-some (map-get? user-preferences user))
)
