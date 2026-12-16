# UF Open Grants — HubSpot Form Answers (copy-paste ready)
> Field kosong bertanda [ISI] = data yang cuma Zacky punya.

---

**Project Name**
```
GasPay — stablecoin fee payments for Uniswap v4
```

**First Name**
```
Agustinus
```

**Last Name**
```
Laben Koting
```

**Email**
```
alfonovakoting@gmail.com
```

**Telegram Handle**
```
[ISI — username TG kamu]
```

**Website URL**
```
https://github.com/Alfonova-Node/gaspay-hook
```

**Project X (Twitter)**
```
https://x.com/Alfonodes182
```

**GitHub Repo or Codebase**
```
https://github.com/Alfonova-Node/gaspay-hook
```

**Project Type**
```
Ecosystem
```

**Project Launch Stage**
```
Prototype (live on Unichain Sepolia testnet, production mainnet deploy funded by this grant)
```

**What are you building, and who is it for?**
```
GasPay lets Uniswap v4 users pay swap fees in USDC instead of ETH — opt-in per swap, fully on-chain, with no solvers and no account abstraction. A v4 hook charges the fee atomically inside the swap call, in the pool's payment token, via CREATE2-deterministic deployment. A stablecoin-first user holding only USDC can swap on v4 today without ever acquiring ETH.

Existing "gasless" UX (UniswapX solvers, ERC-4337 paymasters) depends on off-chain actors or AA infrastructure. GasPay removes that dependency entirely: trustless, atomic, works for any EOA or contract wallet.

Who it's for: (1) wallets and consumer apps integrating v4 that want "pay in USDC" UX without deploying ERC-4337; (2) fintech/neo-bank apps on Unichain whose users hold stablecoins only; (3) v4 developers, who get an audited open-source reference implementation plus a TypeScript SDK.

Proof it works (live on-chain, Unichain Sepolia): hook deployed with the official Circle USDC address (https://sepolia.uniscan.xyz/address/0x6924D761AF12964f18B92992f49916Fe96544080), plus an end-to-end demo where a swap of 1 USDC paid an opt-in fee of exactly 10,000 raw USDC (1%), verified in the hook's balance on-chain. Test suite: 5/5 Foundry tests covering opt-in fee / non-opt-in free / hook-only fee authorization.
```

**How does your project contribute to the Uniswap Ecosystem?**
```
1. Expands the swapper base. Every USDC-only user blocked by the ETH-for-gas requirement is a lost swapper for v4. GasPay converts them without changing Uniswap's architecture — it is a hook on standard v4 pools, opt-in per swap.

2. Reusable open tooling beyond our own product. The deliverables are an audited hook, a TypeScript SDK, and integration docs, so any team can add USDC fee payment to their v4 pools in an afternoon. The hook is only one component; the SDK and docs are what other builders consume.

3. Unichain-native. Unichain's positioning (consumer DeFi, stablecoin on-ramps, gas campaigns) matches this exact UX gap. We deploy to Unichain mainnet first.

Why Uniswap specifically: this is only possible because of v4's hook architecture — the fee is charged in beforeSwap against the PoolManager's settlement model, and the hook's address itself encodes its permission flags. The output is meaningless on any other protocol; this proposal cannot be submitted unchanged anywhere else.
```

**What are your most relevant metrics? (TVL, volume, users, revenue, whatever applies)**
```
Testnet stage — verifiable on-chain evidence only, no vanity claims:

- Live POC deployed: GasPaymentHook with official USDC at 0x6924D761AF12964f18B92992f49916Fe96544080 (tx 0x7ee4879c..., block 70527059) — https://sepolia.uniscan.xyz/address/0x6924D761AF12964f18B92992f49916Fe96544080
- End-to-end demo with on-chain fee verification: hook 0xD4c9D899a6a3b7950a0f5C0d128858f8FDFb8080 collected exactly 10000 raw USDC (1% of a 1-USDC swap), confirmed via balanceOf on-chain
- 5/5 passing Foundry tests on the fee invariant
- Public repo with full source and deployment scripts: https://github.com/Alfonova-Node/gaspay-hook

M3 of this grant defines the adoption metrics we will report against: number of independent integrations, opt-in swap count, and USDC fee volume — all queryable from the hook address.
```

**What will you use the grant for, and what are your milestones?**
```
M0 — DONE, shipped pre-grant at zero cost: POC on Unichain Sepolia (hook deployed via CREATE2, demo pool, live opt-in fee collection verified on-chain, Foundry test suite, public repo).

M1 — Hardening & mainnet (weeks 1–4) — $5,000
NatSpec-complete code, integration docs; apply to the UFSF January cohort for audit subsidy (audit cost to the grant: $0); remediate findings; deploy audited contracts to Unichain mainnet.
Deliverable: mainnet hook address + published audit report.

M2 — SDK & developer experience (weeks 5–8) — $5,000
TypeScript SDK: quote → build opt-in swap calldata → execute (handles executor funding and approvals automatically); reference frontend; integration guide.
Deliverable: npm package + docs site + demo app.

M3 — Adoption & measurement (weeks 9–12) — $4,500
Direct integration support for 2 independent teams building on Unichain; on-chain metrics dashboard (opt-in swaps, USDC fee volume per pool); impact report with verifiable on-chain data.
Deliverable: 2 live third-party integrations + public dashboard.
```

**Requested Grant Amount**
```
$14,500

Breakdown (mapped to milestones):
- $5,000 — Engineering: hardening + Unichain mainnet deployment (M1)
- $5,000 — Engineering: TypeScript SDK + docs site + demo app (M2)
- $4,500 — Engineering: 2 third-party integrations + metrics dashboard + impact report (M3)
- $0 — Audit: covered by UFSF subsidy (applying January cohort), so no grant money is spent on security review
```

**Beyond funding, what support would help most?**
```
- Introductions to wallet teams and consumer apps building on Unichain (distribution for the SDK)
- Technical review of the hook design by v4 core contributors
- Inclusion in Uniswap ecosystem showcases (e.g. HookAtlas, developer highlights)
```

**Tell us about your team? What skills do you have?**
```
Agustinus Laben Koting (Alfonova) — solo builder.

Skills demonstrated in this project: Solidity/Foundry development (v4-core internals, hook permission mining, PoolManager settlement flows), deterministic CREATE2 deployment, and on-chain verification tooling. Security research background as a HackerOne researcher (web/appsec). Shipped: the GasPay POC described above — deployed contracts with verified on-chain behavior across L2 testnets.

GitHub: https://github.com/Alfonova-Node
X: https://x.com/Alfonodes182

First-time grant applicant — the scope and budget are deliberately small and milestone-tight to match that track record.
```

**Have you received prior UF or ecosystem grants?**
```
No.
```

**Upload a pitch deck or product overview** (optional)
```
Deck available on request (previously prepared for the same project's USDC-ecosystem application). [attach kalau ada file]
```

**Anything else you'd like to share?** (optional)
```
- We are applying to the UFSF January cohort for the M1 audit, so no grant funds are spent on security review.
- A parallel application for the same project is in review with Circle's USDC ecosystem grants; UF funds would cover the Uniswap/Unichain-specific deliverables only (SDK, integrations, mainnet deployment) — no overlap.
- Deterministic CREATE2 deployment means the same hook address reproduces on any chain, simplifying multi-chain rollout.
```
