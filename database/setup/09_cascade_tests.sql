-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 09_cascade_tests.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- Demonstrates each referential action. Everything is rolled back at the end.
WHENEVER SQLERROR CONTINUE
SET SERVEROUTPUT ON

-- A) ON DELETE CASCADE: fk_sale_item_sale  (delete a sale -> its items are deleted)
--    (payment has NO ACTION, so remove the payment first to test the cascade cleanly)
VARIABLE v_sale NUMBER
EXEC SELECT MIN(sale_id) INTO :v_sale FROM sale_item;
SELECT COUNT(*) AS items_before FROM sale_item WHERE sale_id = :v_sale;
DELETE FROM payment WHERE sale_id = :v_sale;
DELETE FROM sale    WHERE sale_id = :v_sale;
SELECT COUNT(*) AS items_after  FROM sale_item WHERE sale_id = :v_sale;      -- 0
ROLLBACK;

-- B) ON DELETE SET NULL: fk_product_supplier  (delete a supplier -> product.supplier_id becomes NULL)
VARIABLE v_sup NUMBER
EXEC SELECT MIN(supplier_id) INTO :v_sup FROM product;
SELECT COUNT(*) AS products_with_supplier FROM product WHERE supplier_id = :v_sup;
DELETE FROM supplier WHERE supplier_id = :v_sup;
SELECT COUNT(*) AS still_linked, (SELECT COUNT(*) FROM product WHERE supplier_id IS NULL) AS now_null
FROM   product WHERE supplier_id = :v_sup;                                    -- 0 and >0
ROLLBACK;

-- C) NO ACTION: fk_sale_customer (customer with sales cannot be deleted)
DELETE FROM customer WHERE customer_id = (SELECT MIN(customer_id) FROM sale);   -- ORA-02292 child record found
-- NO ACTION: fk_sale_item_product, fk_product_category, fk_payment_sale
DELETE FROM product  WHERE product_id  = (SELECT MIN(product_id)  FROM sale_item);  -- ORA-02292
DELETE FROM category WHERE category_id = (SELECT MIN(category_id) FROM product);    -- ORA-02292
ROLLBACK;

-- D) Key updates: ON UPDATE CASCADE does not exist in Oracle, and identity keys are never updated.
UPDATE customer SET customer_id = 99999 WHERE customer_id = (SELECT MIN(customer_id) FROM customer); -- ORA-32797 (identity ALWAYS)
ROLLBACK;
