# Data Dictionary: Retail Sales and Transaction Monitoring

**Database:** `mon_20252sen198_grace_rsm_db`  
**DBMS:** Oracle Database  
**Source:** `USER_TAB_COLUMNS` output (40 rows)

---

## 1. CATEGORY (`PK_CATEGORY`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| CATEGORY_ID | NUMBER | N | PK | Unique category identifier |
| CATEGORY_NAME | VARCHAR2 | N | | Name of the product category |
| DESCRIPTION | VARCHAR2 | Y | | Optional description of the category |

---

## 2. CUSTOMER (`PK_CUSTOMER`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| CUSTOMER_ID | NUMBER | N | PK | Unique customer identifier |
| FULL_NAME | VARCHAR2 | N | | Customer full name |
| PHONE | VARCHAR2 | N | | Customer phone number |
| EMAIL | VARCHAR2 | Y | | Customer email address |
| CITY | VARCHAR2 | Y | | Customer city of residence |
| REGISTERED_DATE | DATE | N | | Date customer registered |

---

## 3. EMPLOYEE (`PK_EMPLOYEE`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| EMPLOYEE_ID | NUMBER | N | PK | Unique employee identifier |
| FULL_NAME | VARCHAR2 | N | | Employee full name |
| ROLE | VARCHAR2 | N | | Job role/position |
| HIRE_DATE | DATE | N | | Date of hire |

---

## 4. PAYMENT (`PK_PAYMENT`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| PAYMENT_ID | NUMBER | N | PK | Unique payment identifier |
| SALE_ID | NUMBER | N | FK | References `SALE(SALE_ID)` |
| AMOUNT | NUMBER | N | | Payment amount |
| METHOD | VARCHAR2 | N | | Payment method (e.g., Cash, Card) |
| PAYMENT_DATE | DATE | N | | Date payment was made |

---

## 5. PRODUCT (`PK_PRODUCT`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| PRODUCT_ID | NUMBER | N | PK | Unique product identifier |
| PRODUCT_NAME | VARCHAR2 | N | | Product display name |
| CATEGORY_ID | NUMBER | N | FK | References `CATEGORY(CATEGORY_ID)` |
| SUPPLIER_ID | NUMBER | Y | FK | References `SUPPLIER(SUPPLIER_ID)` |
| UNIT_PRICE | NUMBER | N | | Standard unit selling price |
| STOCK_QTY | NUMBER | N | | Current inventory stock quantity |
| STATUS | VARCHAR2 | N | | Product status (e.g., Active, Inactive) |

---

## 6. SALE (`PK_SALE`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| SALE_ID | NUMBER | N | PK | Unique sale/transaction identifier |
| RECEIPT_NO | VARCHAR2 | N | | Official receipt/invoice number |
| CUSTOMER_ID | NUMBER | N | FK | References `CUSTOMER(CUSTOMER_ID)` |
| EMPLOYEE_ID | NUMBER | N | FK | References `EMPLOYEE(EMPLOYEE_ID)` |
| SALE_DATE | DATE | N | | Date the sale occurred |
| STATUS | VARCHAR2 | N | | Transaction status (e.g., Completed, Voided) |

---

## 7. SALE_ITEM (`PK_SALE_ITEM`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| SALE_ITEM_ID | NUMBER | N | PK | Unique sale line item identifier |
| SALE_ID | NUMBER | N | FK | References `SALE(SALE_ID)` |
| PRODUCT_ID | NUMBER | N | FK | References `PRODUCT(PRODUCT_ID)` |
| QUANTITY | NUMBER | N | | Quantity sold in this line item |
| UNIT_PRICE | NUMBER | N | | Unit price at time of sale |

---

## 8. SUPPLIER (`PK_SUPPLIER`)

| Column Name | Data Type | Nullable | Key | Description |
|---|---|---|---|---|
| SUPPLIER_ID | NUMBER | N | PK | Unique supplier identifier |
| SUPPLIER_NAME | VARCHAR2 | N | | Supplier company name |
| PHONE | VARCHAR2 | Y | | Supplier contact phone |
| EMAIL | VARCHAR2 | Y | | Supplier contact email |

---

## 9. Staging, Control, and Audit Tables

The database also contains the following support tables:

- `STG_RETAIL_RAW` — Raw data landing table
- `STG_RETAIL_CLEAN` — Cleaned staging data
- `STG_RETAIL_WORK` — Transformation workspace
- `PHASE6_CONTROL` — ETL job control
- `PHASE6_AUDIT_LOG` — ETL audit log
- `APP_SECURITY_AUDIT` — Security audit log
- `APP_SESSIONS` — User sessions
- `APP_SETTING` — Application settings
- `APP_USERS` — Application users
- `CLEANING_LOG` — Data cleaning history
- `HOLIDAYS` — Holiday calendar
- `TEST_RESULT` — Test execution results