-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 03_indexes.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- All indexes are in RETAIL_IDX. PK/UQ indexes already exist from 02_constraints.sql.
-- sale_item.sale_id is already covered by uq_sale_item_sale_product (sale_id is its leading column).
-- Run this script AFTER 07_load_tables.sql so the execution plans reflect real data volumes
-- (or run the BEFORE plan, load, then create the indexes).

-- BEFORE plan (screenshot)
EXPLAIN PLAN FOR SELECT product_name FROM product WHERE supplier_id = 3;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Foreign key indexes
CREATE INDEX idx_product_category_id  ON product (category_id)   TABLESPACE retail_idx;  -- join product-category, protects category delete
CREATE INDEX idx_product_supplier_id  ON product (supplier_id)   TABLESPACE retail_idx;  -- join/delete on supplier (SET NULL scan)
CREATE INDEX idx_sale_employee_id     ON sale (employee_id)      TABLESPACE retail_idx;  -- sales per employee
CREATE INDEX idx_sale_item_product_id ON sale_item (product_id)  TABLESPACE retail_idx;  -- sales per product, protects product delete
CREATE INDEX idx_payment_sale_id      ON payment (sale_id)       TABLESPACE retail_idx;  -- payments of a sale

-- Composite index (its leading column customer_id also indexes the FK fk_sale_customer)
CREATE INDEX idx_sale_customer_date   ON sale (customer_id, sale_date) TABLESPACE retail_idx;  -- customer history by date

-- Frequently filtered columns
CREATE INDEX idx_sale_sale_date       ON sale (sale_date)        TABLESPACE retail_idx;  -- daily/monthly reports
CREATE INDEX idx_product_status_category ON product (status, category_id) TABLESPACE retail_idx; -- active catalogue by category

-- Function-based index: case-insensitive customer name search
CREATE INDEX idx_customer_upper_name  ON customer (UPPER(full_name)) TABLESPACE retail_idx;

-- Unique indexes already exist as uq_customer_phone, uq_customer_email, uq_sale_receipt_no.

-- AFTER plan (same query) (screenshot)
EXPLAIN PLAN FOR SELECT product_name FROM product WHERE supplier_id = 3;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

SELECT index_name, table_name, tablespace_name, uniqueness FROM user_indexes ORDER BY table_name, index_name;
