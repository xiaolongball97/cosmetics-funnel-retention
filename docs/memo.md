# Cosmetics shop: funnel, retention and churn

*Portfolio analysis — Lena Yefimova*
*Data: REES46 "eCommerce Events History in Cosmetics Shop" (Kaggle), 1 Oct 2019 – 29 Feb 2020. 20.7M raw events, deduplicated to 19.6M. Built in BigQuery (sandbox, EU). The 680 heavy users (200+ sessions, likely bots or internal) are excluded from every funnel, retention and churn figure.*

---

## Summary

The shop converts 3–4% of sessions. Most buyers never return, but the ~22% who do bring in about half the revenue. A four-rule churn score finds the customers who are slipping away: the top 20% by score churned at 86.5%, against a 62.5% baseline.

*(Retention and churn sections below are to be written in steps 6–7.)*

---

## Q1 — Funnel: where do shoppers drop off?

I report the funnel two ways — by session and by user — because they answer different questions and the session view has a known blind spot.

**Session funnel.** Across 4.5M sessions, 76% are view-only. Cart rate runs 20–26% and session conversion 3.1–3.9% by month, peaking in November (3.86%).

**User funnel, by month** (heavy users excluded):

| Month | Users | Cart users | Buyers | Cart rate | Conversion | Cart→purchase | Buyers, no cart |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2019-10 | 399,249 | 133,494 | 25,569 | 33.4% | 6.4% | 18.9% | 338 |
| 2019-11 | 367,752 | 95,543 | 31,269 | 26.0% | 8.5% | 32.3% | 421 |
| 2019-12 | 369,670 | 83,096 | 25,412 | 22.5% | 6.9% | 30.2% | 322 |
| 2020-01 | 409,580 | 92,269 | 27,982 | 22.5% | 6.8% | 30.0% | 347 |
| 2020-02 | 390,589 | 88,925 | 25,574 | 22.8% | 6.6% | 28.3% | 393 |

**What it shows.** November is the clear peak. Cart rate *falls* from October (33.4% → 26.0%) while conversion *rises* (6.4% → 8.5%) and cart-to-purchase jumps (18.9% → 32.3%): fewer idle carts, more buying intent on the holiday run-up. From December the funnel settles to a steady ~22.5% cart rate and ~6.5–6.9% conversion.

> **October is a warm-up month — read it with care.** It shows the highest add-to-cart rate (33.4%) but the lowest cart-to-purchase (18.9%). This isn't bot traffic — the 680 heavy users are excluded from every funnel figure. It's the user mix: October is the first month in the data, so its users are a blend of genuinely new shoppers and existing customers reappearing from before the window (their earlier history isn't captured — left-censoring). That pads the user base relative to real buying intent. I treat October as baseline-setting and read the comparable trend from November onward, where conversion peaks (8.5%) before settling to ~6.5–6.9% through February.

**Why a user funnel as well as a session one.** At session level, 19% of purchasing sessions have no cart event — session ids are reused, so a cart can sit in an earlier session than the purchase. A user-level funnel with a monthly look-back fixes this: buyers with no cart drop to ~1.3% (the `buyers_with_no_cart` column). The user view is therefore the more honest measure of how carts convert.

> **Cart-to-purchase** = of the users who added to a cart, the share who then bought, i.e. `SUM(carted AND purchased) / SUM(carted)`. It only counts buyers who actually carted, so it is *not* `buyers ÷ cart_users` — the ~1.3% of buyers each month who bought with no cart event are reported separately as `buyers_with_no_cart`. The metric answers "how well do carts convert," not "how many buyers were there."

**Brand angle.** *(To add from `gold.brand_funnel`: the Fix / Grow / Keep / Watch quadrants — popular brands converting below average vs small brands converting well.)*

---

## Q2 — Retention: who comes back?

*(To write — step 6. Cohort repeat rates by first-order month; the ~22% repeat buyers and their share of revenue; October cohort left-censored.)*

---

## Q3 — Churn risk and a designed win-back test

*(To write — step 7. Four-rule score, backtest from the 1 Jan 2020 snapshot, score 0→4 churn 33.0/51.8/58.9/74.3/87.0%, top NTILE(5) group 2,820 customers at 86.5% churn; test sizing 844 per group.)*
