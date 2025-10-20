# Buffy Coin (BUFFY)

A simple, secure SIP-010 fungible token for Stacks (Bitcoin L2) built with Clarinet (Clarity) and JavaScript tests.

## Features
- SIP-010 compatible: name, symbol, decimals, balance, total-supply, transfer, token-uri
- Capped supply: MAX_SUPPLY = 21,000,000 × 10^8
- Admin-only mint respecting cap
- Pause/unpause transfers (circuit breaker)
- Blacklist controls to block compromised addresses
- Self-burn to reduce supply

## Project layout
- `Clarinet.toml` — project config
- `contracts/sip-010-trait.clar` — local SIP-010 trait
- `contracts/buffy-coin.clar` — token implementation
- `tests/` — Deno/TypeScript tests (Clarinet harness)

## Quickstart
1) Install Clarinet: https://docs.hiro.so/clarinet/install
2) From this folder, run:

```bash
clarinet check     # type-check Clarity contracts
clarinet test      # run the JavaScript/TypeScript tests
```

## Contract API (public)
- `transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))) -> (response bool uint)`
- `mint (amount uint) (recipient principal) -> (response bool uint)` [admin]
- `burn (amount uint) -> (response bool uint)`
- `set-paused (flag bool) -> (response bool uint)` [admin]
- `set-blacklist (who principal) (flag bool) -> (response bool uint)` [admin]
- `transfer-ownership (new-admin principal) -> (response bool uint)` [admin]

Read-only (SIP-010): `get-name`, `get-symbol`, `get-decimals`, `get-balance`, `get-total-supply`, `get-token-uri`.

## Notes
- The `admin` is the deployer by default; rotate with `transfer-ownership`.
- Transfers are blocked when paused and for blacklisted senders/recipients.
