-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 01_rank_products_by_category.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- BUSINESS QUESTION: Which products are the best sellers inside each category?
-- DECISION: keep/expand the top 3 per category, review or discount the bottom ranks.
SELECT *
FROM (
  SELECT cat.category_name, p.product_name,
         SUM(si.quantity * si.unit_price) AS revenue,
         RANK()       OVER (PARTITION BY cat.category_name ORDER BY SUM(si.quantity * si.unit_price) DESC) AS rank_in_category,
         DENSE_RANK() OVER (ORDER BY SUM(si.quantity * si.unit_price) DESC)                                AS overall_dense_rank
  FROM   sale_item si
  JOIN   sale s     ON s.sale_id = si.sale_id AND s.status = 'COMPLETED'
  JOIN   product p  ON p.product_id = si.product_id
  JOIN   category cat ON cat.category_id = p.category_id
  GROUP  BY cat.category_name, p.product_name)
WHERE  rank_in_category <= 3
ORDER  BY category_name, rank_in_category;
