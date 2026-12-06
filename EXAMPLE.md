# Seawall by example

A realistic walkthrough of what the protocol is for, who does what, and what each side earns and
risks.

---

## The setting

It is a normal market day. **ETH = $3,000.**

Two parties:

- **A DAO treasury** holds **100 ETH ($300,000)**. It believes in ETH long term but is nervous about
  the next month. Selling would realize a taxable gain and give up the upside. It wants *insurance*,
  not an exit.
- **A yield fund** has **$500,000 USDC** sitting idle. It wants yield on that capital but does not
  want to hand custody of it to another protocol.

Seawall connects them.

---

## The trade

The DAO buys a put on Seawall:

| Term | Value |
|---|---|
| Underlying | ETH |
| Spot (oracle) | $3,000 |
| Strike | **$2,700** (10% below spot) |
| Expiry | 30 days |
| Quantity | 100 ETH |
| Notional | $270,000 |
| Volatility input | 60% |
| Risk-free rate input | 5% |

The on-chain `PricingEngine` quotes the premium:

```
premium per ETH ≈ $77.48   →   total premium ≈ $7,747.89   (2.87% of notional)
```

The DAO pays **$7,747.89**. The LP must make available enough collateral to cover the worst case:

```
maximumPayout = strike × quantity = $2,700 × 100 = $270,000
```

So of the LP's $500,000:

```
reservedLiability   = $270,000   (locked until the option settles)
availableCollateral = $230,000
```

---

## Why each side does it

**The DAO**
- Keeps the 100 ETH — no sale, no taxable event, upside intact.
- Caps its downside below $2,700 for 30 days.
- Pays 2.87% of the notional for that protection.

**The yield fund (LP)**
- Earns **$7,747.89** if ETH finishes at or above $2,700 (2.87% on the reserved capital in 30 days).
- Never gives up custody: the USDC stays in its own wallet and is only *made available* through Aqua.
- Takes the other side of the bet: if ETH falls, it pays the intrinsic value.

---

## The three outcomes

At expiry the settlement price comes from the oracle and the payout is
`max(strike − settlement, 0) × quantity`.

| ETH at expiry | DAO payout | DAO net (vs holding 100 ETH unhedged) | LP net |
|---|---|---|---|
| **$3,500** | $0 | −$7,747.89 premium, but ETH is up $50,000 | **+$7,747.89** |
| **$3,000** | $0 | −$7,747.89 premium | **+$7,747.89** |
| **$2,700** | $0 | −$7,747.89 premium | **+$7,747.89** |
| **$2,000** | $70,000 | −$37,747.89 instead of −$100,000 | **−$62,252.11** |
| **$1,500** | $120,000 | −$47,747.89 instead of −$150,000 | **−$112,252.11** |
| **$0** | $270,000 (max) | −$37,747.89 instead of −$300,000 | **−$262,252.11** |

Read the last column honestly: **the LP's downside is real.** The premium is the compensation for
taking it, and the worst case is capped at the reserved `strike × quantity`, never more.

Notice the DAO's worst case is fixed: `premium + (spot − strike) × quantity = $7,747.89 + $30,000 =
$37,747.89`. That is what "protection" means here.

---

## What Seawall solves

1. **The payout is always funded.** $270,000 is reserved before the option exists. The buyer is not
   trusting a seller's balance sheet — the collateral is there, and the contract enforces it.
2. **The LP keeps custody.** No vault deposit. The USDC stays in the LP's wallet; Aqua records how
   much the protocol may pull. If the balance is not available, settlement reverts instead of paying
   from nowhere.
3. **The price is transparent.** The premium comes from an on-chain model and is enforced at
   purchase — the frontend cannot invent it, and neither side can renegotiate it.
4. **The lifecycle is automatic.** Open, buy, exercise, settle and expire are five SwapVM
   instructions. No keeper, no backend, no paperwork — and the payout always goes to the buyer.
5. **Capital is reusable.** Premiums are pushed into the same pool strategy, so they increase the
   collateral that backs the next options.

---

## What it does not solve (honest limits)

- **The LP can lose more than the premium.** Selling options is a risk position, not a fixed yield.
- **Reserved capital is locked** until the option settles or expires.
- **Model risk.** If the volatility input is too low, the premium is cheap for the buyer and the LP
  eats the difference.
- **Aqua is an allowance layer, not escrow.** A maker can dock a strategy; the protocol then fails
  safely (settlement reverts) rather than paying out from nothing.

---

## The same story, scaled down and running

The terminal demo runs this exact flow with smaller numbers so you can watch it end to end:

```bash
./script/demo-terminal.sh
```

```
LP pool            100,000 USDC
premium quote      $33.224792 per ETH × 4 ETH = 132.89917 USDC
buyer pays         132.89917 USDC   →  position ACTIVE
ETH crashes        $3,000 → $2,000
payout             2,000 USDC       = (2,500 − 2,000) × 4
LP realized PnL    −1,867.10083 USDC
```

Same mechanics as the DAO example above — just a smaller notional, so the whole lifecycle fits in a
few seconds on a local chain.
