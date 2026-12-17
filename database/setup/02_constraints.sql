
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

SELECT e.column_value AS missing_constraint
FROM   TABLE(sys.odcivarchar2list(
  'PK_CATEGORY','PK_SUPPLIER','PK_CUSTOMER','PK_EMPLOYEE','PK_PRODUCT','PK_SALE','PK_SALE_ITEM','PK_PAYMENT',
  'UQ_CATEGORY_CATEGORY_NAME','UQ_SUPPLIER_SUPPLIER_NAME','UQ_CUSTOMER_PHONE','UQ_CUSTOMER_EMAIL',
  'UQ_PRODUCT_PRODUCT_NAME','UQ_SALE_RECEIPT_NO','UQ_SALE_ITEM_SALE_PRODUCT',
  'CK_EMPLOYEE_ROLE','CK_EMPLOYEE_HIRE_DATE','CK_CUSTOMER_EMAIL','CK_PRODUCT_UNIT_PRICE','CK_PRODUCT_STOCK_QTY',
  'CK_PRODUCT_STATUS','CK_SALE_STATUS','CK_SALE_ITEM_QUANTITY','CK_SALE_ITEM_UNIT_PRICE','CK_PAYMENT_AMOUNT','CK_PAYMENT_METHOD',
  'FK_PRODUCT_CATEGORY','FK_PRODUCT_SUPPLIER','FK_SALE_CUSTOMER','FK_SALE_EMPLOYEE','FK_SALE_ITEM_SALE','FK_SALE_ITEM_PRODUCT','FK_PAYMENT_SALE')) e
WHERE  NOT EXISTS (SELECT 1 FROM user_constraints c WHERE c.constraint_name = e.column_value);


ALTER TABLE customer ADD CONSTRAINT uq_customer_phone UNIQUE (phone) USING INDEX TABLESPACE retail_idx;


SELECT table_name, TO_CHAR(COUNT(*)) AS constraints_found
FROM   user_constraints
WHERE  table_name IN ('CATEGORY','SUPPLIER','CUSTOMER','EMPLOYEE','PRODUCT','SALE','SALE_ITEM','PAYMENT')
GROUP  BY table_name ORDER BY 1;


SELECT constraint_name, constraint_type, table_name FROM user_constraints
WHERE  table_name = 'CUSTOMER' ORDER BY constraint_type, constraint_name;-- NO ACTION
