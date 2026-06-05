# Financial KPI Analysis — SQL Portfolio Project

A performance analytics project built with **PostgreSQL** to simulate the kind of data work done in a business analyst or performance analyst role. Covers schema design, KPI reporting, trend analysis, and predictive scoring.

---

## Project Structure

```
financial-kpi-analysis/
├── 01_schema_and_data.sql    # DDL + 120-row seed dataset (2 years × 5 depts)
├── 02_core_kpi_queries.sql   # P&L, YoY growth, budget variance, churn
├── 03_advanced_analysis.sql  # Scorecard, anomaly detection, regression
└── README.md
```

---

## Dataset Overview

| Table | Description |
|---|---|
| `departments` | 5 business units across 3 regions |
| `monthly_financials` | Revenue, expenses, headcount, customer flow (2023–2024) |
| `budget_targets` | Auto-generated targets (8% stretch revenue, 3% expense savings) |

---

## Analyses Included

### Core KPIs (`02_core_kpi_queries.sql`)
- **Monthly P&L Summary** — profit margin %, expense ratio, revenue per head
- **Year-over-Year Growth** — self-join to compare 2024 vs 2023 by month/dept
- **Budget Variance** — actual vs target with `On Target / Near Miss / Below Target` flags
- **Rolling 3-Month Trend** — window functions to smooth seasonality, MoM delta
- **Customer Health** — net customer growth and churn rate using `LAG()`

### Advanced Analysis (`03_advanced_analysis.sql`)
- **Department Scorecard** — composite rank across margin, budget attainment, growth
- **Anomaly Detection** — z-score flagging using `STDDEV()` + 1.5σ threshold
- **Revenue Projection** — `REGR_SLOPE` / `REGR_INTERCEPT` to forecast next month
- **Efficiency Trending** — annual efficiency ratio and revenue-per-head by year
- **Executive Summary** — single-query company-wide snapshot

---

## SQL Techniques Demonstrated

| Technique | Where Used |
|---|---|
| Window functions (`LAG`, `RANK`, `AVG OVER`) | Queries 2–4, Advanced 1–2 |
| CTEs (`WITH` clauses) | Advanced queries 1–3 |
| Self-joins | YoY Growth query |
| Aggregate functions + HAVING | Scorecard, Exec Summary |
| Statistical functions (`STDDEV`, `REGR_SLOPE`) | Anomaly Detection, Projection |
| CASE expressions | Budget Variance, Performance Tier |
| Referential integrity + constraints | Schema design |

---

## How to Run

```bash
# Start a local Postgres instance (Docker)
docker run --name kpi-db -e POSTGRES_PASSWORD=pass -p 5432:5432 -d postgres

# Connect and run scripts in order
psql -h localhost -U postgres -f 01_schema_and_data.sql
psql -h localhost -U postgres -f 02_core_kpi_queries.sql
psql -h localhost -U postgres -f 03_advanced_analysis.sql
```

---

## Key Findings (from 2024 data)

- **Enterprise Sales** leads on profit margin (avg ~61%) and YoY revenue growth (+33%)
- **Marketing** and **Operations** run at a loss (expenses > revenue) — highlighted by the scorecard as "Needs Attention"
- Anomaly detection flags several months in Operations as statistical outliers
- Regression projects Enterprise Sales revenue will cross **$800K/month** by early 2025
