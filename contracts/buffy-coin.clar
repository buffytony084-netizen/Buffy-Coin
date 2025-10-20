;; Buffy Coin (BUFFY) — A secure, SIP-010 fungible token with cap, pause, and blacklist controls
;; Built for Stacks (Bitcoin L2) using Clarity

(impl-trait .sip-010-trait.sip-010-trait)

;; ---------------------
;; Constants & errors
;; ---------------------
(define-constant NAME "Buffy Coin")
(define-constant SYMBOL "BUFFY")
(define-constant DECIMALS u8)
;; Max supply: 21,000,000 * 10^8 = 2,100,000,000,000,000
(define-constant MAX_SUPPLY u2100000000000000)

(define-constant ERR_UNAUTHORIZED u100)
(define-constant ERR_PAUSED u101)
(define-constant ERR_BLACKLISTED u102)
(define-constant ERR_CAP_EXCEEDED u103)
(define-constant ERR_ZERO_AMOUNT u104)
(define-constant ERR_INSUFFICIENT_BALANCE u105)

;; ---------------------
;; Data storage
;; ---------------------
(define-data-var admin principal tx-sender)
(define-data-var paused bool false)
(define-data-var total-supply uint u0)

(define-map balances { account: principal } { amount: uint })
(define-map blacklist { account: principal } { flag: bool })

;; ---------------------
;; Internal helpers
;; ---------------------
(define-read-only (is-blacklisted (who principal))
  (match (map-get? blacklist { account: who })
    entry (get flag entry)
    false
  )
)

(define-read-only (is-admin (who principal))
  (is-eq who (var-get admin))
)

;; ---------------------
;; SIP-010: read-only metadata
;; ---------------------
(define-read-only (get-name)
  (ok NAME)
)

(define-read-only (get-symbol)
  (ok SYMBOL)
)

(define-read-only (get-decimals)
  (ok DECIMALS)
)

(define-read-only (get-token-uri)
  (ok (some "https://example.com/buffy-coin.json"))
)

(define-read-only (get-balance (who principal))
  (ok (default-to u0 (get amount (map-get? balances { account: who }))))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

;; ---------------------
;; Core token logic
;; ---------------------
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (if (var-get paused) (err ERR_PAUSED) (ok true))
    (if (or (is-blacklisted sender) (is-blacklisted recipient)) (err ERR_BLACKLISTED) (ok true))
    (if (is-eq sender tx-sender) (ok true) (err ERR_UNAUTHORIZED))
    (if (is-eq amount u0) (err ERR_ZERO_AMOUNT) (ok true))
    (let (
      (sender-bal (default-to u0 (get amount (map-get? balances { account: sender }))))
    )
      (if (< sender-bal amount)
        (err ERR_INSUFFICIENT_BALANCE)
        (begin
          (map-set balances { account: sender } { amount: (- sender-bal amount) })
          (let ((recip-bal (default-to u0 (get amount (map-get? balances { account: recipient })))) )
            (map-set balances { account: recipient } { amount: (+ recip-bal amount) })
          )
          (ok true)
        )
      )
    )
  )
)

;; Mint new tokens to an address — only admin; respects MAX_SUPPLY
(define-public (mint (amount uint) (recipient principal))
  (begin
    (if (is-admin tx-sender) (ok true) (err ERR_UNAUTHORIZED))
    (if (is-eq amount u0) (err ERR_ZERO_AMOUNT) (ok true))
    (let ((new-supply (+ (var-get total-supply) amount)))
      (if (> new-supply MAX_SUPPLY)
        (err ERR_CAP_EXCEEDED)
        (begin
          (var-set total-supply new-supply)
          (let ((recip-bal (default-to u0 (get amount (map-get? balances { account: recipient })))) )
            (map-set balances { account: recipient } { amount: (+ recip-bal amount) })
          )
          (ok true)
        )
      )
    )
  )
)

;; Burn caller's tokens, reducing total-supply
(define-public (burn (amount uint))
  (begin
    (if (is-eq amount u0) (err ERR_ZERO_AMOUNT) (ok true))
    (let ((bal (default-to u0 (get amount (map-get? balances { account: tx-sender })))) )
      (if (< bal amount)
        (err ERR_INSUFFICIENT_BALANCE)
        (begin
          (map-set balances { account: tx-sender } { amount: (- bal amount) })
          (var-set total-supply (- (var-get total-supply) amount))
          (ok true)
        )
      )
    )
  )
)

;; Admin controls: pause/unpause transfers
(define-public (set-paused (flag bool))
  (if (is-admin tx-sender)
    (begin (var-set paused flag) (ok true))
    (err ERR_UNAUTHORIZED)
  )
)

;; Admin controls: blacklist toggle
(define-public (set-blacklist (who principal) (flag bool))
  (if (is-admin tx-sender)
    (begin
      (if flag
        (map-set blacklist { account: who } { flag: true })
        (map-delete blacklist { account: who })
      )
      (ok true)
    )
    (err ERR_UNAUTHORIZED)
  )
)

;; Admin controls: transfer ownership
(define-public (transfer-ownership (new-admin principal))
  (if (is-admin tx-sender)
    (begin (var-set admin new-admin) (ok true))
    (err ERR_UNAUTHORIZED)
  )
)
