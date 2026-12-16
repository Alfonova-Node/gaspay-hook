# GasPay — Stablecoin fee payments for Uniswap v4

Pay Uniswap v4 swap fees in **USDC instead of ETH**, opt-in per swap, fully on-chain. No solvers, no account abstraction, no trusted third parties — the fee is charged atomically inside the swap by a v4 hook.

**Built for Unichain.** A stablecoin-first user holding only USDC can swap today without ever touching ETH.

## How it works

```
user --(approve)--> SwapExecutor --(unlock)--> PoolManager
                       │                            │
                       │ pre-pull input+fee         │ beforeSwap:
                       │ from user in unlockCallback│ hook pulls feeBps
                       ▼                            │ of notional in USDC
                    swap executes ◄─────────────────┘
                       │
                       ▼
                  output to user
```

- **`GasPaymentHook`** — v4 hook, `beforeSwap`-only permission (CREATE2-mined address encodes the flag). If `hookData` opts in, it pulls `feeBps` of the notional in the pool's payment token (USDC). Non-opt-in swaps pay nothing.
- **`SwapExecutor`** — reference caller. The hook charges the *caller*, so the executor pre-pulls input + fee from the user inside `unlockCallback` before swapping, then settles and delivers output.

## Deployed (Unichain Sepolia, chain 1301)

| Contract | Address |
|---|---|
| GasPaymentHook (official USDC) | [`0x6924D761AF12964f18B92992f49916Fe96544080`](https://sepolia.uniscan.xyz/address/0x6924D761AF12964f18B92992f49916Fe96544080) |
| PoolManager v4 | `0x00B036B58a818B1BC34d502D3fE730Db729e62AC` |
| USDC (Circle native) | `0x31d0220469e10c4E71834a79b1f276d740d3768F` |

**Live demo (mock USDC, fee mechanism verified on-chain):** hook `0xD4c9D899a6a3b7950a0f5C0d128858f8FDFb8080` — pool created, liquidity added, swap of 1 USDC with opt-in fee of exactly **10000 raw (1%)** collected by the hook.

## Build & test

```bash
forge install
forge test        # 5/5 pass: opt-in fee charged / non-opt-in free / hook-only fee authorization
forge build
```

## Status

- ✅ POC shipped: hook + pool + live swap with fee collection verified on-chain
- 🔄 Next: audit (via UFSF), Unichain mainnet deployment, TypeScript SDK

## License

MIT
