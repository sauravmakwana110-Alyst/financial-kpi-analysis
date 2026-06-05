-- ============================================================
-- Core KPI Queries
-- Covers: profitability, efficiency, YoY growth, budget variance
-- ============================================================

-- ─── 1. Monthly P&L Summary ──────────────────────────────
-- Profit margin and expense ratio per department per month

SELECT
    d.dept_name,
    d.region,
    mf.fiscal_year,
    mf.fiscal_month,
    mf.revenue,
    mf.expenses,
    mf.revenue - mf.expenses                              AS gross_profit,
    ROUND((mf.revenue - mf.expenses) / mf.revenue * 100, 1) AS profit_margin_pct,
    ROUND(mf.expenses / mf.revenue * 100, 1)             AS expense_ratio_pct,
    ROUND(mf.revenue / mf.headcount, 0)                  AS revenue_per_head
FROM monthly_financials mf
JOIN departments d USING (dept_id)
ORDER BY mf.fiscal_year, mf.fiscal_month, d.dept_name;


-- ─── 2. Year-over-Year Revenue Growth ────────────────────
-- Compare each month in 2024 vs same month in 2023

WITH yearly AS (
    SELECT
        dept_id,
        fiscal_year,
        fiscal_month,
        revenue
    FROM monthly_financials
    WHERE fiscal_year IN (2023, 2024)
)
SELECT
    d.dept_name,
    cy.fiscal_month,
    cy.revenue                                     AS revenue_2024,
    py.revenue                                     AS revenue_2023,
    cy.revenue - py.revenue                        AS absolute_change,
    ROUND((cy.revenue - py.revenue) / py.revenue * 100, 1) AS yoy_growth_pct
FROM yearly cy
JOIN yearly py
    ON  cy.dept_id      = py.dept_id
    AND cy.fiscal_month = py.fiscal_month
    AND cy.fiscal_year  = 2024
    AND py.fiscal_year  = 2023
JOIN departments d ON d.dept_id = cy.dept_id
ORDER BY d.dept_name, cy.fiscal_month;


-- ─── 3. Budget Variance Analysis ─────────────────────────
-- Actual vs target: which depts are over/under performing?

SELECT
    d.dept_name,
    mf.fiscal_year,
    mf.fiscal_month,
    mf.revenue                                             AS actual_revenue,
    bt.revenue_target,
    mf.revenue - bt.revenue_target                         AS revenue_variance,
    ROUND((mf.revenue - bt.revenue_target) / bt.revenue_target * 100, 1) AS variance_pct,
    CASE
        WHEN mf.revenue >= bt.revenue_target THEN 'On Target'
        WHEN (mf.revenue - bt.revenue_target) / bt.revenue_target >= -0.05 THEN 'Near Miss'
        ELSE 'Below Target'
    END AS performance_flag,
    mf.expenses                                            AS actual_expenses,
    bt.expense_ceiling,
    CASE
        WHEN mf.expenses <= bt.expense_ceiling THEN 'Within Budget'
        ELSE 'Over Budget'
    END AS expense_flag
FROM monthly_financials mf
JOIN departments d       USING (dept_id)
JOIN budget_targets bt
    ON  bt.dept_id      = mf.dept_id
    AND bt.fiscal_year  = mf.fiscal_year
    AND bt.fiscal_month = mf.fiscal_month
ORDER BY mf.fiscal_year, mf.fiscal_month, revenue_variance ASC;


-- ─── 4. Rolling 3-Month Revenue Trend ────────────────────
-- Smooth out seasonality; flag accelerating vs slowing depts

SELECT
    d.dept_name,
    mf.fiscal_year,
    mf.fiscal_month,
    mf.revenue,
    ROUND(
        AVG(mf.revenue) OVER (
            PARTITION BY mf.dept_id
            ORDER BY mf.fiscal_year, mf.fiscal_month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 0
    ) AS rolling_3mo_avg,
    ROUND(
        mf.revenue - LAG(mf.revenue, 1) OVER (
            PARTITION BY mf.dept_id
            ORDER BY mf.fiscal_year, mf.fiscal_month
        ), 0
    ) AS mom_change
FROM monthly_financials mf
JOIN departments d USING (dept_id)
ORDER BY d.dept_name, mf.fiscal_year, mf.fiscal_month;


-- ─── 5. Customer Health: Net Growth & Churn Rate ─────────

SELECT
    d.dept_name,
    mf.fiscal_year,
    mf.fiscal_month,
    mf.new_customers,
    mf.churned_customers,
    mf.new_customers - mf.churned_customers AS net_customer_growth,
    ROUND(
        mf.churned_customers::NUMERIC /
        NULLIF(
            LAG(mf.new_customers + mf.churned_customers) OVER (
                PARTITION BY mf.dept_id
                ORDER BY mf.fiscal_year, mf.fiscal_month
            ), 0
        ) * 100, 2
    ) AS churn_rate_pct
FROM monthly_financials mf
JOIN departments d USING (dept_id)
ORDER BY d.dept_name, mf.fiscal_year, mf.fiscal_month;
