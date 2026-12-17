-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 04_customer_quartiles_ntile.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- BUSINESS QUESTION: Which customers belong to the top 25% by spending, and how much do they contribute?
-- DECISION: target the top quartile with loyalty rewards; design win-back offers for the bottom quartile.
SELECT full_name, total_spent,
       NTILE(4)      OVER (ORDER BY total_spent DESC)               AS spending_quartile,
       ROUND(100 * RATIO_TO_REPORT(total_spent) OVER (), 2)         AS pct_of_all_revenue,
       ROW_NUMBER()  OVER (ORDER BY total_spent DESC)               AS position
FROM   vw_customer_spending
WHERE  purchases > 0
ORDER  BY position;
