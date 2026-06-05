-- ============================================================
-- Advanced Analysis
-- Covers: ranking, performance tiers, outlier detection,
--         linear trend projection, efficiency scoring
-- ============================================================

-- ─── 1. Department Performance Scorecard ─────────────────
-- Composite score ranking depts across multiple KPIs

WITH kpis AS (
    SELECT
        d.dept_id,
        d.dept_name,
        SUM(mf.revenue - mf.expenses)                     AS total_profit,
        ROUND(SUM(mf.revenue - mf.expenses)
              / NULLIF(SUM(mf.revenue), 0) * 100, 1)      AS avg_margin_pct,
        ROUND(AVG(
            (mf.revenue - bt.revenue_target)
            / NULLIF(bt.revenue_target, 0) * 100
        ), 1)                                              AS avg_budget_attainment_pct,
        ROUND(SUM(mf.new_customers - mf.churned_customers)
              ::NUMERIC / COUNT(*), 1)                    AS avg_net_cust_growth
    FROM monthly_financials mf
    JOIN departments d USING (dept_id)
    JOIN budget_targets bt
        ON bt.dept_id      = mf.dept_id
        AND bt.fiscal_year  = mf.fiscal_year
        AND bt.fiscal_month = mf.fiscal_month
    WHERE mf.fiscal_year = 2024
    GROUP BY d.dept_id, d.dept_name
),
ranked AS (
    SELECT *,
        RANK() OVER (ORDER BY avg_margin_pct           DESC) AS margin_rank,
        RANK() OVER (ORDER BY avg_budget_attainment_pct DESC) AS budget_rank,
        RANK() OVER (ORDER BY avg_net_cust_growth       DESC) AS growth_rank
    FROM kpis
)
SELECT
    dept_name,
    total_profit,
    avg_margin_pct,
    avg_budget_attainment_pct,
    avg_net_cust_growth,
    ROUND((margin_rank + budget_rank + growth_rank)::NUMERIC / 3, 1) AS composite_rank_score,
    CASE
        WHEN (margin_rank + budget_rank + growth_rank) <= 5  THEN 'Top Performer'
        WHEN (margin_rank + budget_rank + growth_rank) <= 10 THEN 'Solid Performer'
        ELSE 'Needs Attention'
    END AS performance_tier
FROM ranked
ORDER BY composite_rank_score;


-- ─── 2. Outlier Detection: Revenue Anomalies ─────────────
-- Flag months where revenue deviates > 1.5 std devs from dept mean
-- Useful for surfacing data integrity issues or one-time events

WITH stats AS (
    SELECT
        dept_id,
        AVG(revenue)    AS mean_rev,
        STDDEV(revenue) AS stddev_rev
    FROM monthly_financials
    GROUP BY dept_id
)
SELECT
    d.dept_name,
    mf.fiscal_year,
    mf.fiscal_month,
    mf.revenue,
    ROUND(s.mean_rev, 0)                                  AS dept_mean_revenue,
    ROUND((mf.revenue - s.mean_rev) / NULLIF(s.stddev_rev, 0), 2) AS z_score,
    CASE
        WHEN ABS((mf.revenue - s.mean_rev) / NULLIF(s.stddev_rev, 0)) > 1.5
        THEN 'Anomaly'
        ELSE 'Normal'
    END AS anomaly_flag
FROM monthly_financials mf
JOIN departments d USING (dept_id)
JOIN stats s ON s.dept_id = mf.dept_id
ORDER BY ABS((mf.revenue - s.mean_rev) / NULLIF(s.stddev_rev, 0)) DESC;


-- ─── 3. Simple Linear Trend Projection ───────────────────
-- Use SQL regression functions to project next-month revenue
-- Demonstrates use of REGR_SLOPE / REGR_INTERCEPT

WITH indexed AS (
    SELECT
        dept_id,
        fiscal_year * 12 + fiscal_month AS time_index,
        revenue
    FROM monthly_financials
    WHERE fiscal_year = 2024
),
regression AS (
    SELECT
        dept_id,
        REGR_SLOPE(revenue, time_index)     AS slope,
        REGR_INTERCEPT(revenue, time_index) AS intercept,
        MAX(time_index)                     AS last_index
    FROM indexed
    GROUP BY dept_id
)
SELECT
    d.dept_name,
    ROUND(slope, 0)                                           AS monthly_revenue_trend,
    ROUND(slope * (last_index + 1) + intercept, 0)           AS projected_next_month_revenue,
    CASE
        WHEN slope > 0 THEN 'Growing'
        WHEN slope < 0 THEN 'Declining'
        ELSE 'Flat'
    END AS trend_direction
FROM regression r
JOIN departments d USING (dept_id)
ORDER BY monthly_revenue_trend DESC;


-- ─── 4. Efficiency Ratio Trending ────────────────────────
-- Are departments becoming more or less efficient over time?

SELECT
    d.dept_name,
    mf.fiscal_year,
    SUM(mf.revenue)                                        AS annual_revenue,
    SUM(mf.expenses)                                       AS annual_expenses,
    ROUND(SUM(mf.revenue) / NULLIF(SUM(mf.expenses), 0), 3) AS efficiency_ratio,
    ROUND(SUM(mf.revenue) / AVG(mf.headcount), 0)         AS revenue_per_head_annual,
    ROUND(
        (SUM(mf.revenue) - SUM(mf.expenses)) /
        NULLIF(SUM(mf.revenue), 0) * 100, 1
    )                                                      AS annual_profit_margin_pct
FROM monthly_financials mf
JOIN departments d USING (dept_id)
GROUP BY d.dept_name, mf.fiscal_year
ORDER BY d.dept_name, mf.fiscal_year;


-- ─── 5. Executive Summary View ───────────────────────────
-- Single query for a C-suite one-pager (latest full year)

SELECT
    'Full Company'                                         AS entity,
    SUM(revenue)                                           AS total_revenue,
    SUM(expenses)                                          AS total_expenses,
    SUM(revenue) - SUM(expenses)                           AS total_profit,
    ROUND((SUM(revenue) - SUM(expenses)) / SUM(revenue) * 100, 1) AS company_margin_pct,
    SUM(new_customers) - SUM(churned_customers)            AS net_customers_added,
    ROUND(SUM(revenue) / AVG(headcount), 0)                AS avg_revenue_per_head,
    ROUND(SUM(revenue) / NULLIF(SUM(expenses), 0), 3)      AS overall_efficiency_ratio
FROM monthly_financials
WHERE fiscal_year = 2024;
