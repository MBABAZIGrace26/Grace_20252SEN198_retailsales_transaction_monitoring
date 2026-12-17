
SET DEFINE OFF
SET SERVEROUTPUT ON

DECLARE
  v_n NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_n FROM stg_retail_clean;
  IF v_n = 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'STG_RETAIL_CLEAN is empty: run the cleaning scripts (06a, 06b, 06c) first.');
  END IF;
  SELECT (SELECT COUNT(*) FROM category) + (SELECT COUNT(*) FROM supplier) + (SELECT COUNT(*) FROM customer)
       + (SELECT COUNT(*) FROM employee) + (SELECT COUNT(*) FROM product)  + (SELECT COUNT(*) FROM sale)
       + (SELECT COUNT(*) FROM sale_item) + (SELECT COUNT(*) FROM payment) INTO v_n FROM dual;
  IF v_n > 0 THEN
    RAISE_APPLICATION_ERROR(-20002, 'The target tables already contain rows. Empty them first (see the DELETE block at the end of this file).');
  END IF;
END;
/

-- 1. CATEGORY
INSERT INTO category (category_name)
SELECT DISTINCT category_name FROM stg_retail_clean;

-- 2. SUPPLIER (supplier is optional in the raw data)
INSERT INTO supplier (supplier_name)
SELECT DISTINCT supplier_name FROM stg_retail_clean WHERE supplier_name IS NOT NULL;

-- 3. CUSTOMER (one row per phone number; the e-mail is UNIQUE, so it is kept only for the first phone that uses it)
INSERT INTO customer (full_name, phone, email, city)
SELECT full_name, phone,
       CASE WHEN email IS NOT NULL AND INSTR(email, '@') > 1
             AND ROW_NUMBER() OVER (PARTITION BY email ORDER BY phone) = 1 THEN email END,
       city
FROM  (SELECT MAX(customer_name)  AS full_name, customer_phone AS phone,
              MAX(customer_email) AS email,     MAX(city)      AS city
       FROM   stg_retail_clean
       GROUP  BY customer_phone);

-- 4. EMPLOYEE
INSERT INTO employee (full_name)
SELECT DISTINCT employee_name FROM stg_retail_clean WHERE employee_name IS NOT NULL;

-- 5. PRODUCT (one row per product name; price = highest price seen; supplier optional)
INSERT INTO product (product_name, category_id, supplier_id, unit_price)
SELECT t.product_name, c.category_id, sp.supplier_id, t.unit_price
FROM  (SELECT product_name, MAX(category_name) AS category_name,
              MAX(supplier_name) AS supplier_name, MAX(unit_price) AS unit_price
       FROM   stg_retail_clean
       GROUP  BY product_name) t
JOIN       category c  ON c.category_name  = t.category_name
LEFT JOIN  supplier sp ON sp.supplier_name = t.supplier_name;


INSERT INTO sale (receipt_no, customer_id, employee_id, sale_date, status)
SELECT t.receipt_no, cu.customer_id, e.employee_id, t.sale_date, t.status
FROM  (SELECT receipt_no, MAX(customer_phone) AS phone, MAX(employee_name) AS employee_name,
              MIN(sale_date) AS sale_date, MAX(status) AS status
       FROM   stg_retail_clean
       GROUP  BY receipt_no) t
JOIN  customer cu ON cu.phone     = t.phone
JOIN  employee e  ON e.full_name  = t.employee_name;


INSERT INTO sale_item (sale_id, product_id, quantity, unit_price)
SELECT s.sale_id, p.product_id, t.qty, t.price
FROM  (SELECT receipt_no, product_name, SUM(quantity) AS qty, MAX(unit_price) AS price
       FROM   stg_retail_clean
       GROUP  BY receipt_no, product_name) t
JOIN  sale s    ON s.receipt_no   = t.receipt_no
JOIN  product p ON p.product_name = t.product_name;


INSERT INTO payment (sale_id, amount, method, payment_date)
SELECT s.sale_id, SUM(t.quantity * t.unit_price), MAX(t.payment_method), MIN(t.sale_date)
FROM   stg_retail_clean t JOIN sale s ON s.receipt_no = t.receipt_no
GROUP  BY s.sale_id;

COMMIT;

SELECT 'CATEGORY' AS table_name, TO_CHAR(COUNT(*)) AS rows_loaded FROM category
UNION ALL SELECT 'SUPPLIER',  TO_CHAR(COUNT(*)) FROM supplier
UNION ALL SELECT 'CUSTOMER',  TO_CHAR(COUNT(*)) FROM customer
UNION ALL SELECT 'EMPLOYEE',  TO_CHAR(COUNT(*)) FROM employee
UNION ALL SELECT 'PRODUCT',   TO_CHAR(COUNT(*)) FROM product
UNION ALL SELECT 'SALE',      TO_CHAR(COUNT(*)) FROM sale
UNION ALL SELECT 'SALE_ITEM', TO_CHAR(COUNT(*)) FROM sale_item
UNION ALL SELECT 'PAYMENT',   TO_CHAR(COUNT(*)) FROM payment;

SELECT constraint_name, constraint_type, table_name FROM user_constraints
WHERE  table_name IN ('CATEGORY','SUPPLIER','CUSTOMER','EMPLOYEE','PRODUCT','SALE','SALE_ITEM','PAYMENT')
AND    NOT REGEXP_LIKE(constraint_name, '^(PK|FK|UQ|CK|NN)_') ORDER BY 1;


