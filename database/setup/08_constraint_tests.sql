-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 08_constraint_tests.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- Each statement below MUST fail. Screenshot the Oracle error for each one.
WHENEVER SQLERROR CONTINUE
SET SERVEROUTPUT ON

-- PRIMARY KEY (duplicate key; identity is GENERATED ALWAYS so use an existing id via UPDATE)
UPDATE category SET category_id = (SELECT MIN(category_id) FROM category)
WHERE  category_id = (SELECT MAX(category_id) FROM category);          -- ORA-00001 pk_category / ORA-32796

-- NOT NULL
INSERT INTO category (category_name) VALUES (NULL);                    -- ORA-01400 nn_category_name

-- UNIQUE
INSERT INTO category (category_name) SELECT category_name FROM category FETCH FIRST 1 ROW ONLY;  -- ORA-00001 uq_category_category_name

-- CHECK
INSERT INTO product (product_name, category_id, unit_price)
  VALUES ('Test Negative Price', (SELECT MIN(category_id) FROM category), -5);   -- ORA-02290 ck_product_unit_price
INSERT INTO product (product_name, category_id, unit_price, status)
  VALUES ('Test Bad Status', (SELECT MIN(category_id) FROM category), 10, 'BROKEN'); -- ORA-02290 ck_product_status
INSERT INTO payment (sale_id, amount, method) VALUES ((SELECT MIN(sale_id) FROM sale), 10, 'BARTER'); -- ORA-02290 ck_payment_method

-- FOREIGN KEY (parent does not exist)
INSERT INTO product (product_name, category_id, unit_price) VALUES ('Orphan Product', 999999, 10);  -- ORA-02291 fk_product_category

-- DEFAULT (this one is ACCEPTED: shows defaults being applied)
INSERT INTO product (product_name, category_id, unit_price)
  VALUES ('Default Test Product', (SELECT MIN(category_id) FROM category), 10);
SELECT product_name, stock_qty, status FROM product WHERE product_name = 'Default Test Product';  -- 0, ACTIVE
ROLLBACK;

-- Constraint status (screenshot): all must be ENABLED / VALIDATED
COL constraint_name FORMAT A30
COL table_name FORMAT A12
SELECT constraint_name,
       DECODE(constraint_type,'P','PRIMARY KEY','R','FOREIGN KEY','U','UNIQUE','C','CHECK/NOT NULL') AS ctype,
       table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('CATEGORY','SUPPLIER','CUSTOMER','EMPLOYEE','PRODUCT','SALE','SALE_ITEM','PAYMENT')
ORDER  BY table_name, constraint_type, constraint_name;
