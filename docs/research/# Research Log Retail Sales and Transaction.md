# Research Log: Retail Sales and Transaction Monitoring

**Research Topic:** Retail sales data collection and transaction anomaly monitoring mechanisms
**Log Date:** December 17, 2026
**Research Stage:** Literature review and framework construction

---

## 1. Research Background and Problem Definition

Retail sales monitoring and transaction monitoring are two related but distinct domains.
The former focuses on "how much was sold and how well it sold," serving operational
decision-making and performance evaluation; the latter focuses on "whether transactions
are normal and whether there are anomalies," serving risk control and compliance.

Core question: Under what conditions can retail sales data be transformed into
effective transaction monitoring signals? What mature frameworks exist in current
practice, and what gaps remain?

---

## 2. Collection of Retail Sales Data and Indicator Systems

### 2.1 Official Statistical Definitions

- China NBS "total retail sales of consumer goods": comprehensive survey above
  designated size + sample survey below threshold. Macro-level supply/purchasing power.
- Canada MRTS: sales, e-commerce sales, outlet counts by province/CMA; mandatory
  response; released ~52 days after reference month (monthly timeliness).

Research note: Official retail statistics are "lag + aggregation." Suitable for trend
judgment and benchmarking, not real-time transaction monitoring. Monitoring requires
transaction-level granularity.

### 2.2 Transaction-Level Data Fields (T-LOG)

Fields: store ID, product ID, transaction time, transaction ID, quantity, current
price, profit, promotion ID, customer ID/category.

| Field | Sales Analysis Use | Transaction Monitoring Use |
|---|---|---|
| Store ID | Regional performance comparison | Cross-store anomaly deviation |
| Product ID | Category sales ranking | Abnormal single-item concentration |
| Time | Time-of-day sales trends | Off-hours transactions |
| Quantity | Basket size analysis | Bulk anomalies |
| Price | Discount effectiveness | Price tampering / abnormal discounts |
| Promotion | Campaign ROI | Promotion abuse detection |
| Customer | Repeat purchase analysis | Multi-account/multi-card behavior |

Research note: Same data, different lens. Sales looks at aggregation; monitoring looks
at deviation. Monitoring needs no extra data source, but different computation logic.

---

## 3. Core Mechanisms of Transaction Monitoring

### 3.1 Rule-Driven: Thresholds and Velocity

- InComm TMS: monitors sales amount and transaction count (24h), alerts on threshold.
- Visa: "threshold and velocity rules" — rapid/large payments, high-frequency activity,
  refunds to non-original accounts.
- Pros: transparent, interpretable, easy to deploy.
- Cons: manual configuration, slow response to novel fraud, false positives/negatives.

### 3.2 Behavioral Analysis: From Single Transactions to Patterns

- Core logic: establish normal baseline per customer/store/terminal, detect deviation.
- InComm case gap: intruder swipes multiple similar cards, total under store threshold,
  TMS misses it. HMM on transaction sequences with sliding windows detects "transition
  points." Applied to ~400,000 Walmart transactions; highest transition point matched
  injected fraud simulation time.
- Research note: Rules catch "point anomalies"; behavior catches "sequence anomalies."
  Retail insider fraud, card testing, refund abuse often appear as sequences.

### 3.3 Multi-Source Fusion: Cross-Validation

- Video-vs-POS patent: video-detected item count compared with POS-scanned count;
  mismatch flagged as suspicious.
- Real-time vs static data: static stores historical aggregates; real-time stream
  compared against expected range; deviation triggers alert.
- Research note: Retail has both "data traces" and "physical traces." Video, inventory,
  weighing data can validate transaction data. Strong in brick-and-mortar; harder in
  e-commerce.

---

## 4. Intersection of Sales Monitoring and Transaction Monitoring

### 4.1 Sales Dashboards as Monitoring Front-Ends

- ShopDesk (WooCommerce): today's orders/sales, 7/30/90-day comparisons, daily charts,
  pending orders, low-stock, best sellers. Low-stock and backlog alerts are already
  operational anomaly monitoring.
- NexaFlow Intelligence: conversion funnel, checkout abandonment, journey conversion,
  product conversion. Sudden abandonment rise or conversion drop = sales issue AND
  monitoring signal.

### 4.2 Architectural Insights from Real-Time Sales Monitoring

- Sumundi Keepsales: offline recording + later sync, multi-store unified account,
  real-time inventory, low-stock/expiry alerts. Implies: monitoring cannot assume
  constant connectivity; edge recording and central aggregation must decouple.
- Chicago Fed CARTS: eight weekly indicators + Census monthly data → weekly retail
  index. "High-frequency proxy + low-frequency benchmark calibration" transferable
  to transaction monitoring.

---

## 5. Research Gaps and Directions

### 5.1 Identified Gaps

1. **Rules vs behavioral integration unclear.** Pure rules (TMS) or pure models (HMM);
   no engineering architecture for combining them. Priority, alert grading, manual
   review triggers need systematic design.
2. **No industry-standard retail monitoring indicators.** Finance has risk scores
   (Visa 0–99); retail has no equivalent. What is a "retail transaction risk score"?
3. **Governance boundary blurred.** Sales wants complete/granular data; monitoring
   wants minimization. Same log: sales keeps customer IDs, risk may anonymize.
   Tension rarely discussed.

### 5.2 Next Research Plan

- **Short-term (1–2 weeks):** Compile retail transaction anomaly type list (internal
  theft, refund fraud, card testing, promotion abuse, false returns); match each with
  observable data signals and monitoring methods.
- **Medium-term (3–4 weeks):** Build conceptual framework: data layer (field specs),
  rule layer (threshold/velocity templates), behavioral layer (baseline + deviation
  logic), alert layer (grading + disposition). Walk through a convenience-store or
  specialty-store scenario.
- **Long-term:** Real-time payments (RTP) impact. Instant, typically irrevocable
  settlement compresses the response window; higher latency requirements on
  monitoring architecture.

---

## 6. Key References

| No. | Source | Core Contribution |
|---|---|---|
| [1] | ShopDesk plugin docs | Monitoring boundaries of sales dashboards |
| [2] | OECD China retail statistics | Official retail sales collection definitions |
| [3] | Visa transaction monitoring guide | Rules + behavior + AI layered framework |
| [4] | T-LOG patent literature | Transaction-level field specifications |
| [6] | Canada MRTS | Monthly retail survey methodology |
| [8] | InComm TMS case | Rule limits and HMM behavioral detection |
| [10] | Chicago Fed CARTS | High-frequency + low-frequency benchmark fusion |
| [11] | Real-time/static data fusion patent | Cross-source validation architecture |
| [13] | NexaFlow plugin | Sales conversion and behavioral signal intersection |
| [15] | Video-transaction comparison patent | Physical traces validating data traces |

---

**Log Author:** Research Assistant
**Next Update:** After framework walkthrough is completed