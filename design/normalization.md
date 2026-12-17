# Database Normalization: Retail Sales and Transaction Monitoring

**Database:** `mon_20252sen198_grace_rsm_db`
**Scope:** Existing retail schema (CATEGORY, PRODUCT, SUPPLIER, CUSTOMER, EMPLOYEE,
SALE, SALE_ITEM, PAYMENT) plus transaction monitoring/audit/staging tables.

---

## 1. Purpose

This document maps the existing retail schema to normalization forms (UNF → 1NF →
2NF → 3NF → BCNF), documents functional dependencies, and explains how the
staging and audit tables support transaction monitoring without violating
normalization in the core tables.

---

## 2. Unnormalized Form (UNF)

A raw retail file (`STG_RETAIL_RAW`) typically contains repeating groups and
redundant descriptors in one flat structure:

- Sale header details repeated per item (sale date, customer, employee, store info)
- Product name and category name repeated on every line
- Payment details mixed with sale line items
- Supplier details repeated per product

Issues: repeating groups, partial dependencies, transitive dependencies,
and mixed entity types in a single relation.

---

## 3. First Normal Form (1NF)

**Rule:** Atomic values, no repeating groups, each row uniquely identifiable.

Actions taken in the schema:
- `SALE_ITEM` splits multi-item sales into one row per product line (composite PK
  `PK_SALE_ITEM`).
- `SALE` holds one row per transaction header (PK `PK_SALE`).
- Reference entities are separated: `CATEGORY`, `PRODUCT`, `SUPPLIER`, `CUSTOMER`,
  `EMPLOYEE`, `PAYMENT`.
- Staging table `STG_RETAIL_RAW` is intentionally denormalized as a landing zone;
  cleaning moves data into normalized targets via `STG_RETAIL_CLEAN` and
  `STG_RETAIL_WORK`.

1NF core relations:
- SALE (sale header)
- SALE_ITEM (sale line items)
- PRODUCT
- CATEGORY
- SUPPLIER
- CUSTOMER
- EMPLOYEE
- PAYMENT

---

## 4. Second Normal Form (2NF)

**Rule:** 1NF + no partial dependency on part of a composite key.

Check `SALE_ITEM`:
- Composite primary key `PK_SALE_ITEM` (typically `sale_id` + `line_no` or
  `sale_item_id`).
- Line-level attributes (`product_id`, `qty`, `unit_price`, `discount`) depend on
  the full line key.
- Sale-level attributes (`sale_date`, `customer_id`, `employee_id`, `payment_id`)
  depend only on `sale_id` and live in `SALE`, not `SALE_ITEM`.

Result: `SALE` and `SALE_ITEM` satisfy 2NF.

Check `PRODUCT`:
- Product-level attributes depend on `product_id` (PK `PK_PRODUCT`), not on
  `category_id`.
- `category_id` is a FK to `CATEGORY` (PK `PK_CATEGORY`), so category name is not
  duplicated in `PRODUCT`.

Check `PAYMENT`:
- Payment attributes depend on `payment_id` (PK `PK_PAYMENT`); linked to `SALE`
  by FK.

---

## 5. Third Normal Form (3NF)

**Rule:** 2NF + no transitive dependency (non-key attribute depending on another
non-key attribute).

Actions reflected in the schema:
- `CATEGORY` extracted (PK `PK_CATEGORY`) so `category_name` does not transitively
  depend on `PRODUCT`.
- `SUPPLIER` extracted (PK `PK_SUPPLIER`) so supplier name/contact details do not
  transitively depend on `PRODUCT`.
- `CUSTOMER` extracted (PK `PK_CUSTOMER`) so customer name/tier do not transitively
  depend on `SALE`.
- `EMPLOYEE` extracted (PK `PK_EMPLOYEE`) so employee name/role do not transitively
  depend on `SALE`.
- `PAYMENT` extracted (PK `PK_PAYMENT`) so payment method/amount/status do not
  transitively depend on `SALE`.

All core relations now satisfy 3NF.

---

## 6. Boyce-Codd Normal Form (BCNF)

**Rule:** Every determinant is a candidate key.

- `CATEGORY`: determinant `category_id` (PK) → BCNF.
- `CUSTOMER`: determinant `customer_id` (PK) → BCNF.
- `EMPLOYEE`: determinant `employee_id` (PK) → BCNF.
- `PAYMENT`: determinant `payment_id` (PK) → BCNF.
- `PRODUCT`: determinant `product_id` (PK) → BCNF.
- `SALE`: determinant `sale_id` (PK) → BCNF.
- `SALE_ITEM`: determinant `PK_SALE_ITEM` → BCNF.
- `SUPPLIER`: determinant `supplier_id` (PK) → BCNF.

No BCNF violations in the core retail tables.

---

## 7. Derived and Calculated Attributes

| Attribute | Source | Handling |
|---|---|---|
| line_total | qty × unit_price − discount | View / computed column |
| sale_total | SUM(line_total) per sale | Aggregation view |
| item_count | COUNT(lines) per sale | Aggregation view |

Derived values are not stored in core tables to prevent update anomalies.

---

## 8. Staging and Audit Tables (Intentional Denormalization)

| Table | Role | Normalization Note |
|---|---|---|
| STG_RETAIL_RAW | Raw landing zone | Deliberately denormalized (UNF) |
| STG_RETAIL_CLEAN | Cleaned staging | Partially normalized for load |
| STG_RETAIL_WORK | Transform workspace | Temporary, non-production |
| PHASE6_CONTROL | ETL control | Single-entity control table |
| PHASE6_AUDIT_LOG | Audit trail | Append-only, no update anomalies |
| APP_SECURITY_AUDIT | Security audit | Append-only |
| APP_SESSIONS | Session tracking | Single-entity |
| APP_SETTING | Key-value config | Single-entity |
| APP_USERS | User accounts | Single-entity |
| CLEANING_LOG | Data cleaning log | Append-only |
| HOLIDAYS | Reference calendar | Single-entity |
| TEST_RESULT | Test output | Append-only |

Staging tables are exempt from full normalization by design; their purpose is
extract/clean/transform before loading normalized targets.

---

## 9. Monitoring Extensions (3NF/BCNF-Consistent)

If you add real-time transaction monitoring on top of the existing schema:

- `ALERT_RULE (rule_id PK, rule_name, rule_type, threshold_value, active_flag)`
- `ALERT_EVENT (alert_id PK, rule_id FK, sale_id FK, alert_time, severity, status)`
- `BEHAVIOR_BASELINE (baseline_id PK, entity_type, entity_id, metric_name,
  baseline_value, updated_at)`

These preserve 3NF/BCNF: one entity per table, no duplicated descriptive attributes.