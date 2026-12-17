
SET DEFINE OFF

BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE  table_name IN ('PAYMENT','SALE_ITEM','SALE','PRODUCT','CUSTOMER','EMPLOYEE','SUPPLIER','CATEGORY')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE "' || t.table_name || '" CASCADE CONSTRAINTS PURGE';
  END LOOP;
END;
/

CREATE TABLE category (
  category_id    NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_category_id NOT NULL,
  category_name  VARCHAR2(60)  CONSTRAINT nn_category_name NOT NULL,
  description    VARCHAR2(200)
) TABLESPACE retail_data;

CREATE TABLE supplier (
  supplier_id    NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_supplier_id NOT NULL,
  supplier_name  VARCHAR2(100) CONSTRAINT nn_supplier_name NOT NULL,
  phone          VARCHAR2(20),
  email          VARCHAR2(100)
) TABLESPACE retail_data;

CREATE TABLE customer (
  customer_id      NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_customer_id NOT NULL,
  full_name        VARCHAR2(100) CONSTRAINT nn_customer_full_name NOT NULL,
  phone            VARCHAR2(20)  CONSTRAINT nn_customer_phone NOT NULL,
  email            VARCHAR2(100),
  city             VARCHAR2(60),
  registered_date  DATE DEFAULT SYSDATE CONSTRAINT nn_customer_registered NOT NULL
) TABLESPACE retail_data;

CREATE TABLE employee (
  employee_id  NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_employee_id NOT NULL,
  full_name    VARCHAR2(100) CONSTRAINT nn_employee_full_name NOT NULL,
  role         VARCHAR2(20)  DEFAULT 'CASHIER' CONSTRAINT nn_employee_role NOT NULL,
  hire_date    DATE          DEFAULT SYSDATE CONSTRAINT nn_employee_hire_date NOT NULL
) TABLESPACE retail_data;

CREATE TABLE product (
  product_id    NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_product_id NOT NULL,
  product_name  VARCHAR2(100) CONSTRAINT nn_product_name NOT NULL,
  category_id   NUMBER(10)    CONSTRAINT nn_product_category_id NOT NULL,
  supplier_id   NUMBER(10),
  unit_price    NUMBER(10,2)  CONSTRAINT nn_product_unit_price NOT NULL,
  stock_qty     NUMBER(8)     DEFAULT 0 CONSTRAINT nn_product_stock_qty NOT NULL,
  status        VARCHAR2(15)  DEFAULT 'ACTIVE' CONSTRAINT nn_product_status NOT NULL
) TABLESPACE retail_data;

CREATE TABLE sale (
  sale_id         NUMBER(10)   GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_sale_id NOT NULL,
  receipt_no      VARCHAR2(30) CONSTRAINT nn_sale_receipt_no NOT NULL,
  customer_id     NUMBER(10)   CONSTRAINT nn_sale_customer_id NOT NULL,
  employee_id     NUMBER(10)   CONSTRAINT nn_sale_employee_id NOT NULL,
  sale_date       DATE         DEFAULT SYSDATE CONSTRAINT nn_sale_sale_date NOT NULL,
  status          VARCHAR2(15) DEFAULT 'COMPLETED' CONSTRAINT nn_sale_status NOT NULL
) TABLESPACE retail_data;

CREATE TABLE sale_item (
  sale_item_id  NUMBER(10)   GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_sale_item_id NOT NULL,
  sale_id       NUMBER(10)   CONSTRAINT nn_sale_item_sale_id NOT NULL,
  product_id    NUMBER(10)   CONSTRAINT nn_sale_item_product_id NOT NULL,
  quantity      NUMBER(6)    CONSTRAINT nn_sale_item_quantity NOT NULL,
  unit_price    NUMBER(10,2) CONSTRAINT nn_sale_item_unit_price NOT NULL
) TABLESPACE retail_data;

CREATE TABLE payment (
  payment_id    NUMBER(10)   GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_payment_id NOT NULL,
  sale_id       NUMBER(10)   CONSTRAINT nn_payment_sale_id NOT NULL,
  amount        NUMBER(12,2) CONSTRAINT nn_payment_amount NOT NULL,
  method        VARCHAR2(15) CONSTRAINT nn_payment_method NOT NULL,
  payment_date  DATE         DEFAULT SYSDATE CONSTRAINT nn_payment_date NOT NULL
) TABLESPACE retail_data;

-- PRIMARY KEYS
ALTER TABLE category  ADD CONSTRAINT pk_category  PRIMARY KEY (category_id)  USING INDEX TABLESPACE retail_idx;
ALTER TABLE supplier  ADD CONSTRAINT pk_supplier  PRIMARY KEY (supplier_id)  USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer  ADD CONSTRAINT pk_customer  PRIMARY KEY (customer_id)  USING INDEX TABLESPACE retail_idx;
ALTER TABLE employee  ADD CONSTRAINT pk_employee  PRIMARY KEY (employee_id)  USING INDEX TABLESPACE retail_idx;
ALTER TABLE product   ADD CONSTRAINT pk_product   PRIMARY KEY (product_id)   USING INDEX TABLESPACE retail_idx;
ALTER TABLE sale      ADD CONSTRAINT pk_sale      PRIMARY KEY (sale_id)      USING INDEX TABLESPACE retail_idx;
ALTER TABLE sale_item ADD CONSTRAINT pk_sale_item PRIMARY KEY (sale_item_id) USING INDEX TABLESPACE retail_idx;
ALTER TABLE payment   ADD CONSTRAINT pk_payment   PRIMARY KEY (payment_id)   USING INDEX TABLESPACE retail_idx;

-- UNIQUE
ALTER TABLE category  ADD CONSTRAINT uq_category_category_name  UNIQUE (category_name) USING INDEX TABLESPACE retail_idx;
ALTER TABLE supplier  ADD CONSTRAINT uq_supplier_supplier_name  UNIQUE (supplier_name) USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer  ADD CONSTRAINT uq_customer_phone          UNIQUE (phone)         USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer  ADD CONSTRAINT uq_customer_email          UNIQUE (email)         USING INDEX TABLESPACE retail_idx;
ALTER TABLE product   ADD CONSTRAINT uq_product_product_name    UNIQUE (product_name)  USING INDEX TABLESPACE retail_idx;
ALTER TABLE sale      ADD CONSTRAINT uq_sale_receipt_no         UNIQUE (receipt_no)    USING INDEX TABLESPACE retail_idx;
ALTER TABLE sale_item ADD CONSTRAINT uq_sale_item_sale_product  UNIQUE (sale_id, product_id) USING INDEX TABLESPACE retail_idx;

-- CHECK
ALTER TABLE employee  ADD CONSTRAINT ck_employee_role        CHECK (role IN ('CASHIER','MANAGER','SUPERVISOR'));
ALTER TABLE employee  ADD CONSTRAINT ck_employee_hire_date   CHECK (hire_date >= DATE '1990-01-01');
ALTER TABLE customer  ADD CONSTRAINT ck_customer_email       CHECK (email IS NULL OR INSTR(email,'@') > 1);
ALTER TABLE product   ADD CONSTRAINT ck_product_unit_price   CHECK (unit_price > 0);
ALTER TABLE product   ADD CONSTRAINT ck_product_stock_qty    CHECK (stock_qty >= 0);
ALTER TABLE product   ADD CONSTRAINT ck_product_status       CHECK (status IN ('ACTIVE','DISCONTINUED'));
ALTER TABLE sale      ADD CONSTRAINT ck_sale_status          CHECK (status IN ('COMPLETED','REFUNDED','CANCELLED'));
ALTER TABLE sale_item ADD CONSTRAINT ck_sale_item_quantity   CHECK (quantity > 0);
ALTER TABLE sale_item ADD CONSTRAINT ck_sale_item_unit_price CHECK (unit_price > 0);
ALTER TABLE payment   ADD CONSTRAINT ck_payment_amount       CHECK (amount > 0);
ALTER TABLE payment   ADD CONSTRAINT ck_payment_method       CHECK (method IN ('CASH','CARD','MOBILE_MONEY'));

-- FOREIGN KEYS (rule shown at the end of each line)
ALTER TABLE product   ADD CONSTRAINT fk_product_category  FOREIGN KEY (category_id) REFERENCES category (category_id);                      -- NO ACTION
ALTER TABLE product   ADD CONSTRAINT fk_product_supplier  FOREIGN KEY (supplier_id) REFERENCES supplier (supplier_id) ON DELETE SET NULL;  -- SET NULL
ALTER TABLE sale      ADD CONSTRAINT fk_sale_customer     FOREIGN KEY (customer_id) REFERENCES customer (customer_id);                      -- NO ACTION
ALTER TABLE sale      ADD CONSTRAINT fk_sale_employee     FOREIGN KEY (employee_id) REFERENCES employee (employee_id);                      -- NO ACTION
ALTER TABLE sale_item ADD CONSTRAINT fk_sale_item_sale    FOREIGN KEY (sale_id)     REFERENCES sale (sale_id) ON DELETE CASCADE;            -- CASCADE
ALTER TABLE sale_item ADD CONSTRAINT fk_sale_item_product FOREIGN KEY (product_id)  REFERENCES product (product_id);                        -- NO ACTION
ALTER TABLE payment   ADD CONSTRAINT fk_payment_sale      FOREIGN KEY (sale_id)     REFERENCES sale (sale_id);



CREATE TABLE customer (
  customer_id      NUMBER(10)    GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_customer_id NOT NULL,
  full_name        VARCHAR2(100) CONSTRAINT nn_customer_full_name NOT NULL,
  phone            VARCHAR2(20)  CONSTRAINT nn_customer_phone NOT NULL,
  email            VARCHAR2(100),
  city             VARCHAR2(60),
  registered_date  DATE DEFAULT SYSDATE CONSTRAINT nn_customer_registered NOT NULL
) TABLESPACE retail_data;

ALTER TABLE customer ADD CONSTRAINT pk_customer PRIMARY KEY (customer_id) USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer ADD CONSTRAINT uq_customer_phone UNIQUE (phone) USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer ADD CONSTRAINT uq_customer_email UNIQUE (email) USING INDEX TABLESPACE retail_idx;
ALTER TABLE customer ADD CONSTRAINT ck_customer_email CHECK (email IS NULL OR INSTR(email,'@') > 1);
ALTER TABLE sale ADD CONSTRAINT fk_sale_customer FOREIGN KEY (customer_id) REFERENCES customer (customer_id);


SELECT table_name FROM user_tables WHERE table_name IN ('CATEGORY','SUPPLIER','CUSTOMER','EMPLOYEE','PRODUCT','SALE','SALE_ITEM','PAYMENT') ORDER BY 1;