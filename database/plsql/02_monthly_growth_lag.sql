-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 02_monthly_growth_lag.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- BUSINESS QUESTION: How does each month's revenue compare with the previous month?
-- DECISION: spot declining months early, plan promotions and stock for seasonal peaks.
SELECT month_start, revenue,
       LAG(revenue) OVER (ORDER BY month_start)                                  AS previous_month,
       revenue - LAG(revenue) OVER (ORDER BY month_start)                        AS change_amount,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month_start))
                 / NULLIF(LAG(revenue) OVER (ORDER BY month_start), 0), 1)       AS change_pct
FROM (
  SELECT TRUNC(s.sale_date, 'MM') AS month_start, SUM(si.quantity * si.unit_price) AS revenue
  FROM   sale s JOIN sale_item si ON si.sale_id = s.sale_id
  WHERE  s.status = 'COMPLETED'
  GROUP  BY TRUNC(s.sale_date, 'MM'))
ORDER  BY month_start;
