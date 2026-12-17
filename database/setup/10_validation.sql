-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 10_validation.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
SET LINESIZE 200 PAGESIZE 100

-- 1. Row counts: staging vs tables (explain differences in the report)
SELECT 'raw rows'                 AS what, COUNT(*) AS n FROM stg_retail_raw
UNION ALL SELECT 'after cleaning', COUNT(*) FROM stg_retail_clean
UNION ALL SELECT 'distinct receipts (clean) vs SALE', COUNT(DISTINCT receipt_no) FROM stg_retail_clean
UNION ALL SELECT 'SALE', COUNT(*) FROM sale
UNION ALL SELECT 'distinct receipt+product (clean) vs SALE_ITEM',
          COUNT(*) FROM (SELECT DISTINCT receipt_no, product_name FROM stg_retail_clean)
UNION ALL SELECT 'SALE_ITEM', COUNT(*) FROM sale_item
UNION ALL SELECT 'distinct phones (clean) vs CUSTOMER', COUNT(DISTINCT customer_phone) FROM stg_retail_clean
UNION ALL SELECT 'CUSTOMER', COUNT(*) FROM customer
UNION ALL SELECT 'PRODUCT', COUNT(*) FROM product;

-- 2. Orphan checks: every query must return 0
SELECT COUNT(*) AS orphan_product_category FROM product p WHERE NOT EXISTS (SELECT 1 FROM category c WHERE c.category_id = p.category_id);
SELECT COUNT(*) AS orphan_sale_customer    FROM sale s    WHERE NOT EXISTS (SELECT 1 FROM customer c WHERE c.customer_id = s.customer_id);
SELECT COUNT(*) AS orphan_sale_employee    FROM sale s    WHERE NOT EXISTS (SELECT 1 FROM employee e WHERE e.employee_id = s.employee_id);
SELECT COUNT(*) AS orphan_item_sale        FROM sale_item i WHERE NOT EXISTS (SELECT 1 FROM sale s WHERE s.sale_id = i.sale_id);
SELECT COUNT(*) AS orphan_item_product     FROM sale_item i WHERE NOT EXISTS (SELECT 1 FROM product p WHERE p.product_id = i.product_id);
SELECT COUNT(*) AS orphan_payment_sale     FROM payment y WHERE NOT EXISTS (SELECT 1 FROM sale s WHERE s.sale_id = y.sale_id);

-- 3. Business rule: payment equals the sum of the sale lines (0 mismatches)
SELECT COUNT(*) AS payment_mismatch
FROM   payment y JOIN (SELECT sale_id, SUM(quantity*unit_price) tot FROM sale_item GROUP BY sale_id) t ON t.sale_id = y.sale_id
WHERE  y.amount <> t.tot;

-- 4. All constraints enabled and validated: must return no rows
SELECT constraint_name, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('CATEGORY','SUPPLIER','CUSTOMER','EMPLOYEE','PRODUCT','SALE','SALE_ITEM','PAYMENT')
  AND  (status <> 'ENABLED' OR validated <> 'VALIDATED');

-- 5. Re-enable and validate if you disabled anything for the bulk load:
-- ALTER TABLE <table> ENABLE VALIDATE CONSTRAINT <name>;
