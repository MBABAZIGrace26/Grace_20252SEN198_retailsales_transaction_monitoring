SET SERVEROUTPUT ON
DROP TABLE cleaning_log PURGE;
DROP TABLE stg_retail_work PURGE;
DROP TABLE stg_retail_clean PURGE;
CREATE TABLE cleaning_log (
  step_no       NUMBER,
  step_name     VARCHAR2(120),
  rows_changed  NUMBER,
  logged_at     DATE DEFAULT SYSDATE
) TABLESPACE retail_data;

CREATE TABLE stg_retail_work TABLESPACE retail_data AS SELECT * FROM stg_retail_raw;

DECLARE
  v_step NUMBER := 0;
  PROCEDURE log_step(p_name VARCHAR2, p_rows NUMBER) IS
  BEGIN
    v_step := v_step + 1;
    INSERT INTO cleaning_log (step_no, step_name, rows_changed) VALUES (v_step, p_name, p_rows);
    DBMS_OUTPUT.PUT_LINE('Step ' || v_step || ': ' || p_name || ' -> ' || p_rows || ' rows');
  END;
  
BEGIN
  -- 1. Trim leading/trailing spaces and collapse repeated inner spaces
  UPDATE stg_retail_work SET
    receipt_no     = TRIM(REGEXP_REPLACE(receipt_no,    ' {2,}', ' ')),
    sale_date      = TRIM(sale_date),
    customer_name  = TRIM(REGEXP_REPLACE(customer_name, ' {2,}', ' ')),
    customer_phone = TRIM(customer_phone),
    customer_email = TRIM(customer_email),
    city           = TRIM(REGEXP_REPLACE(city,          ' {2,}', ' ')),
    employee_name  = TRIM(REGEXP_REPLACE(employee_name, ' {2,}', ' ')),
    product_name   = TRIM(REGEXP_REPLACE(product_name,  ' {2,}', ' ')),
    category_name  = TRIM(REGEXP_REPLACE(category_name, ' {2,}', ' ')),
    supplier_name  = TRIM(REGEXP_REPLACE(supplier_name, ' {2,}', ' ')),
    unit_price     = TRIM(unit_price),
    quantity       = TRIM(quantity),
    payment_method = TRIM(payment_method),
    status         = TRIM(status)
  WHERE  receipt_no <> TRIM(REGEXP_REPLACE(receipt_no, ' {2,}', ' '))
     OR sale_date <> TRIM(REGEXP_REPLACE(sale_date, ' {2,}', ' '))
     OR customer_name <> TRIM(REGEXP_REPLACE(customer_name, ' {2,}', ' '))
     OR customer_phone <> TRIM(REGEXP_REPLACE(customer_phone, ' {2,}', ' '))
     OR customer_email <> TRIM(REGEXP_REPLACE(customer_email, ' {2,}', ' '))
     OR city <> TRIM(REGEXP_REPLACE(city, ' {2,}', ' '))
     OR employee_name <> TRIM(REGEXP_REPLACE(employee_name, ' {2,}', ' '))
     OR product_name <> TRIM(REGEXP_REPLACE(product_name, ' {2,}', ' '))
     OR category_name <> TRIM(REGEXP_REPLACE(category_name, ' {2,}', ' '))
     OR supplier_name <> TRIM(REGEXP_REPLACE(supplier_name, ' {2,}', ' '))
     OR unit_price <> TRIM(REGEXP_REPLACE(unit_price, ' {2,}', ' '))
     OR quantity <> TRIM(REGEXP_REPLACE(quantity, ' {2,}', ' '))
     OR payment_method <> TRIM(REGEXP_REPLACE(payment_method, ' {2,}', ' '))
     OR status <> TRIM(REGEXP_REPLACE(status, ' {2,}', ' '));
  log_step('Trim spaces / collapse double spaces (all columns)', SQL%ROWCOUNT);

  -- 2. Empty strings and placeholders become real NULLs
  UPDATE stg_retail_work SET
    customer_email = CASE WHEN UPPER(customer_email) IN ('N/A','NULL','-','') THEN NULL ELSE customer_email END,
    supplier_name  = CASE WHEN UPPER(supplier_name)  IN ('N/A','NULL','-','') THEN NULL ELSE supplier_name  END
  WHERE  UPPER(customer_email) IN ('N/A','NULL','-') OR UPPER(supplier_name) IN ('N/A','NULL','-');
  log_step('Placeholders (N/A, NULL, -) replaced by NULL', SQL%ROWCOUNT);

  -- 3. Standardise letter case of names, category, city and e-mail
  --    (product and supplier names are only trimmed: INITCAP would turn "1L" into "1l")
  UPDATE stg_retail_work SET
    customer_name = INITCAP(customer_name), employee_name = INITCAP(employee_name),
    category_name = INITCAP(category_name), city = INITCAP(city),
    customer_email = LOWER(customer_email)
  WHERE  customer_name  <> INITCAP(customer_name) OR employee_name <> INITCAP(employee_name)
     OR  category_name  <> INITCAP(category_name) OR city          <> INITCAP(city)
     OR  customer_email <> LOWER(customer_email);
  log_step('Standardise case (INITCAP names/category/city, lower e-mail)', SQL%ROWCOUNT);

  -- 3b. City spelling variants
  UPDATE stg_retail_work SET city = 'Kigali' WHERE city = 'Kigali City';
  log_step('Merge city variant "Kigali City" into "Kigali"', SQL%ROWCOUNT);

  -- 4. Phone numbers: keep digits and a leading +, then +250 7.. becomes 07..
  UPDATE stg_retail_work SET customer_phone = REGEXP_REPLACE(customer_phone, '[^0-9+]', '')
  WHERE  customer_phone <> REGEXP_REPLACE(customer_phone, '[^0-9+]', '');
  log_step('Phone numbers stripped of spaces, dashes, brackets', SQL%ROWCOUNT);

  UPDATE stg_retail_work SET customer_phone = '0' || SUBSTR(customer_phone, 5)
  WHERE  customer_phone LIKE '+250%';
  log_step('Phone numbers +250... converted to local 0... format', SQL%ROWCOUNT);

  -- 5. Merge spelling variants of payment method
  UPDATE stg_retail_work SET payment_method = CASE
      WHEN UPPER(payment_method) IN ('CASH','CSH') THEN 'CASH'
      WHEN UPPER(payment_method) IN ('CARD','CREDIT CARD','DEBIT CARD','VISA','MASTERCARD') THEN 'CARD'
      WHEN UPPER(payment_method) IN ('MOMO','MOBILE MONEY','MOBILE_MONEY','MTN MOMO','AIRTEL MONEY') THEN 'MOBILE_MONEY'
      ELSE UPPER(payment_method) END
  WHERE  payment_method <> CASE
      WHEN UPPER(payment_method) IN ('CASH','CSH') THEN 'CASH'
      WHEN UPPER(payment_method) IN ('CARD','CREDIT CARD','DEBIT CARD','VISA','MASTERCARD') THEN 'CARD'
      WHEN UPPER(payment_method) IN ('MOMO','MOBILE MONEY','MOBILE_MONEY','MTN MOMO','AIRTEL MONEY') THEN 'MOBILE_MONEY'
      ELSE UPPER(payment_method) END;
  log_step('Merge payment method variants (CASH / CARD / MOBILE_MONEY)', SQL%ROWCOUNT);

  -- 6. Merge spelling variants of sale status
  UPDATE stg_retail_work SET status = CASE
      WHEN UPPER(status) IN ('COMPLETED','COMPLETE','DONE','PAID','') OR status IS NULL THEN 'COMPLETED'
      WHEN UPPER(status) IN ('REFUNDED','REFUND','RETURNED') THEN 'REFUNDED'
      WHEN UPPER(status) IN ('CANCELLED','CANCELED','VOID') THEN 'CANCELLED'
      ELSE UPPER(status) END;
  log_step('Merge status variants (COMPLETED / REFUNDED / CANCELLED)', SQL%ROWCOUNT);

  -- 7. Remove exact duplicate rows (keep the first copy)
  DELETE FROM stg_retail_work w WHERE w.ROWID NOT IN (
    SELECT MIN(ROWID) FROM stg_retail_work
    GROUP  BY receipt_no, sale_date, customer_phone, product_name, quantity, unit_price);
  log_step('Duplicate rows removed', SQL%ROWCOUNT);

  COMMIT;
END;
/
SELECT table_name FROM user_tables
WHERE  table_name IN ('CLEANING_LOG','STG_RETAIL_WORK','STG_RETAIL_CLEAN') ORDER BY 1;

-- 8. Convert types: typed copy used by the load. Values that are not a valid date/number become NULL
--    and those rows are then removed (counted below). Plain CASE/REGEXP is used so it works on any Oracle version.
CREATE TABLE stg_retail_clean TABLESPACE retail_data AS
SELECT receipt_no,
       CASE WHEN REGEXP_LIKE(sale_date, '^[0-9]{4}-[0-9]{2}-[0-9]{2}')   THEN TO_DATE(SUBSTR(sale_date, 1, 10), 'YYYY-MM-DD')
            WHEN REGEXP_LIKE(sale_date, '^[0-9]{2}/[0-9]{2}/[0-9]{4}')   THEN TO_DATE(SUBSTR(sale_date, 1, 10), 'DD/MM/YYYY')
       END AS sale_date,
       customer_name, customer_phone, customer_email, city, employee_name,
       product_name, NVL(category_name, 'Uncategorized') AS category_name, supplier_name,
       CASE WHEN REGEXP_LIKE(unit_price, '^[0-9]+(\.[0-9]+)?$') THEN TO_NUMBER(unit_price, '999999999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''') END AS unit_price,
       CASE WHEN REGEXP_LIKE(quantity,   '^[0-9]+$')              THEN TO_NUMBER(quantity) END AS quantity,
       payment_method, status
FROM   stg_retail_work;
SELECT TO_CHAR(COUNT(*)) AS clean_rows FROM stg_retail_clean;  
DECLARE v_bad NUMBER; BEGIN
  SELECT COUNT(*) INTO v_bad FROM stg_retail_clean
  WHERE sale_date IS NULL OR unit_price IS NULL OR quantity IS NULL OR unit_price <= 0 OR quantity <= 0
        OR receipt_no IS NULL OR customer_phone IS NULL OR product_name IS NULL;
  INSERT INTO cleaning_log (step_no, step_name, rows_changed) VALUES (10, 'Type conversion: unusable rows (bad date/number/NULL key)', v_bad);
  DELETE FROM stg_retail_clean
  WHERE sale_date IS NULL OR unit_price IS NULL OR quantity IS NULL OR unit_price <= 0 OR quantity <= 0
        OR receipt_no IS NULL OR customer_phone IS NULL OR product_name IS NULL;
  COMMIT;
END;
/

SELECT TO_CHAR((SELECT COUNT(*) FROM cleaning_log))     AS log_rows,
       TO_CHAR((SELECT COUNT(*) FROM stg_retail_work))  AS work_rows,
       TO_CHAR((SELECT COUNT(*) FROM stg_retail_clean)) AS clean_rows
FROM dual;
