# UF Open Grants — Application Draft
**Category: Ecosystem** (developer tooling, SDKs, protocol integrations)
**Stage: Early prototype — POC shipped on testnet**

---

## Project Name
**GasPay — Stablecoin-denominated fee payment rails for Uniswap v4**

## Project Type
Developer tooling / protocol infrastructure (open-source)

## Contact
- Name: Agustinus Laben Koting
- Email: alfonovakoting@gmail.com
- Telegram: [TG handle]
- X: @Alfonodes182
- GitHub: https://github.com/Alfonova-Node

## What are you building, and who is it for?

GasPay lets Uniswap v4 users pay swap fees in **USDC instead of ETH**, opt-in per swap, fully on-chain and trustless.

Today, a user holding only USDC cannot swap on v4 without first acquiring ETH — a dead end for stablecoin-first users, who are the majority in emerging markets and in fiat-onramp funnels. Existing "gasless" solutions (UniswapX/solvers, ERC-4337 paymasters like Circle's) all depend on off-chain actors or account-abstraction infrastructure. GasPay removes that dependency: the fee is charged **atomically inside the swap call** by a v4 hook, in the pool's payment token, with no solver, no signatures, no trusted third party.

**Who it's for:**
- **Wallets and consumer apps** integrating Uniswap v4 that want to offer "pay in USDC" checkout-style UX without deploying ERC-4337 infrastructure.
- **Fintech/neo-bank apps on Unichain** whose users hold stablecoins only.
- **v4 developers**, who get a reusable, audited reference implementation + SDK for fee-denominated hooks.

## How does your project contribute to the Uniswap Ecosystem?

1. **Expands the addressable swapper base.** Every USDC-only user who is blocked by the ETH-for-gas requirement is a lost swapper for v4. GasPay converts them without changing Uniswap's architecture — it is a hook on standard v4 pools.
2. **Reusable open tooling for other teams.** The deliverables include an audited hook, a TypeScript SDK, and integration docs so any team can add USDC fee payment to their v4 pools in an afternoon. This is the Ecosystem-category contribution: other builders benefit beyond our own product.
3. **Unichain-native fit.** Unichain is positioned as the DeFi chain; its user acquisition funnel (free gas campaigns, stablecoin on-ramps) aligns exactly with "pay fees in USDC." We deploy on Unichain first.

**Why Uniswap specifically:** GasPay is only possible because of v4's hook architecture — the fee is charged in `beforeSwap` against the PoolManager's settlement model. The output (audited hook + SDK + docs) is v4-specific and would be meaningless on any other protocol.

## Technical plan (architecture summary)

- **GasPaymentHook** (IHooks, v4-core): on `beforeSwap`, if `hookData` opts in, pulls `feeBps` of the swap notional in USDC from the caller and credits the PoolManager. Non-opt-in swaps are untouched (zero overhead). The hook is permissioned to `beforeSwap` only (address mined via CREATE2 to encode the flag).
- **SwapExecutor**: reference caller that pre-pulls input + fee from the end user inside `unlockCallback`, guaranteeing correct settlement ordering (the hook collects the fee from the caller, not the user, so callers must fund it — the SDK handles this).
- **Fee model**: `feeBps` basis points of notional, denominated in the hook's payment token (USDC, 6 decimals). Configurable per deployment.
- **Deterministic deployment**: CREATE2 proxy (`0x4e59...56C`) with mined salt so the hook address provably encodes its permission flags.

**Verified progress (on-chain, Unichain Sepolia, chain 1301):**
- Official-USDC hook deployed: `0x6924D761AF12964f18B92992f49916Fe96544080` (tx `0x7ee4879c...8ad9e`, block 70527059)
- End-to-end demo: mock-USDC pool created, liquidity added, live swap executed with 1% opt-in fee — **fee of 10000 raw USDC verified collected by the hook on-chain** (`0xD4c9D899a6a3b7950a0f5C0d128858f8FDFb8080`)
- Test suite: 5/5 forge tests pass (opt-in fee charged / non-opt-in free / hook-only fee authorization)
- Repo: https://github.com/Alfonova-Node/gaspay-hook (commit `ee885a3`)

## Most relevant metrics

Testnet stage — honest, verifiable numbers only:
- Live POC: deployed hook + pool + swap with fee collection verified on-chain (links above)
- 5/5 passing Foundry tests covering the fee invariant
- No TVL/volume claims at this stage; M3 defines the adoption metrics we will report against

## What will you use the grant for, and what are your milestones?

**M0 — DONE (no cost, shipped pre-grant):** POC on Unichain Sepolia: hook deployed via CREATE2, demo pool, live opt-in fee collection verified on-chain, Foundry test suite.

**M1 — Hardening & mainnet (weeks 1–4) — $5,000**
- Public repo, NatSpec-complete code, integration docs
- Apply to UFSF January cohort for audit subsidy (audit cost itself: $0 via UFSF)
- Security hardening pass against audit findings
- Deploy audited contracts to **Unichain mainnet**
- *Deliverable: mainnet hook address + published audit report*

**M2 — SDK & developer experience (weeks 5–8) — $5,000**
- TypeScript SDK: quote → build swap calldata with opt-in fee → execute (handles executor funding + approvals)
- Reference frontend demo + integration guide
- *Deliverable: npm package + docs site + demo app*

**M3 — Adoption & measurement (weeks 9–12) — $4,500**
- Support **2 independent teams** integrating GasPay into their v4 frontends/wallets (direct integration support)
- On-chain metrics dashboard: swaps with opt-in fee, USDC fee volume, by pool
- Impact report with verifiable on-chain data
- *Deliverable: 2 live third-party integrations + public dashboard*

## Requested Grant Amount: **$14,500**

| Line item | Cost | Milestone |
|---|---|---|
| Engineering (hardening, mainnet deploy) | $5,000 | M1 |
| Engineering (SDK, docs, demo app) | $5,000 | M2 |
| Engineering (integration support ×2, dashboard, reporting) | $4,500 | M3 |
| Audit | $0 (UFSF subsidy, applied in M1) | — |

## Beyond funding, what support would help most?
- Introduction to wallet teams and consumer apps building on Unichain
- Technical review of the hook design by Uniswap v4 core contributors
- Inclusion in v4 hook ecosystem showcases (HookAtlas etc.)

## Team
**Agustinus Laben Koting (Alfonova)** — solo builder. Background in smart-contract development and security research (HackerOne researcher). Shipped: the GasPay POC described above; multiple deployed contracts across L2 testnets. GitHub: https://github.com/Alfonova-Node. First-time grant applicant — scope deliberately kept small and milestone-tight.

## Have you received prior UF or ecosystem grants?
No.

## Anything else?
- We are applying to the **UFSF January 2026 cohort** for the audit (M1) — so no grant money is spent on audits.
- A parallel USDC-ecosystem grant application has been submitted to Circle (in review) for the same project; UF funds are for the Uniswap/Unichain-specific deliverables (SDK, integrations, mainnet deployment).
- Deterministic CREATE2 deployment means the same hook address can be redeployed across chains, simplifying multi-chain rollout.
