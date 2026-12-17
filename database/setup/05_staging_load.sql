SELECT table_name
FROM user_tables
ORDER BY table_name;
CREATE TABLE stg_retail_raw (
    receipt_no      VARCHAR2(200),
    sale_date       VARCHAR2(200),
    customer_name   VARCHAR2(200),
    customer_phone  VARCHAR2(200),
    customer_email  VARCHAR2(200),
    city            VARCHAR2(200),
    employee_name   VARCHAR2(200),
    product_name    VARCHAR2(200),
    category_name   VARCHAR2(200),
    supplier_name   VARCHAR2(200),
    unit_price      VARCHAR2(200),
    quantity        VARCHAR2(200),
    payment_method  VARCHAR2(200),
    status          VARCHAR2(200)
) TABLESPACE retail_data;
SELECT table_name
FROM user_tables
WHERE table_name = 'STG_RETAIL_RAW';