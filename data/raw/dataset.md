# Retail Sales and Transaction Manager

## Dataset Description and Normalization

## 1. Dataset Overview

This project uses a retail sales transaction dataset to monitor sales,
customers, products, employees, suppliers, categories, and payments.

The original dataset contains one row for each product line in a
receipt. A receipt number can therefore appear on multiple rows when a
customer purchases several products.

### Original dataset columns

  Column             Description
  ------------------ --------------------------------
  `receipt_no`       Receipt or transaction number
  `sale_date`        Date of the transaction
  `customer_name`    Customer name
  `customer_phone`   Customer phone number
  `customer_email`   Customer email
  `city`             Customer city
  `employee_name`    Cashier who processed the sale
  `product_name`     Product purchased
  `category_name`    Product category
  `supplier_name`    Product supplier
  `unit_price`       Price per unit
  `quantity`         Quantity purchased
  `payment_method`   Payment method
  `status`           Transaction status

## 2. Problems in the Original Dataset

The original dataset contains repeated information and inconsistent
values that need to be addressed before loading the final database.

  -----------------------------------------------------------------------
  Issue                   Example                 Required treatment
  ----------------------- ----------------------- -----------------------
  Repeated receipt        One receipt appears on  Store the receipt once
  numbers                 several product rows    in `SALE` and its
                                                  products in `SALE_ITEM`

  Repeated customer       Customer information    Store customer details
  details                 repeats across product  once in `CUSTOMER`
                          rows                    

  Inconsistent phone      `+250 700 000 099`,     Standardize only when
  formats                 `0700 000 099`, `7E+08` the original number can
                                                  be verified

  Inconsistent payment    `MoMo`, `MTN MoMo`,     Standardize to a
  methods                 `MOBILE_MONEY`          consistent value such
                                                  as `MOBILE_MONEY`

  Inconsistent statuses   `DONE`, `complete`,     Standardize equivalent
                          `COMPLETED`             values to `COMPLETED`

  Missing supplier        `N/A`                   Store as NULL and
                                                  review if necessary

  Inconsistent            `KIGALI`, `Kigali`      Standardize text
  capitalization                                  formatting

  Missing or malformed    Some rows have shifted  Check against the
  fields                  or missing values       source and correct or
                                                  quarantine
  -----------------------------------------------------------------------

**Data-quality note:** `########` in an Excel date column usually
indicates that the column is too narrow to display the date. Check the
underlying value before deciding that the date is missing. Do not invent
missing dates, phone numbers, or supplier details.

## 3. Normalization Process

### Unnormalized Form (UNF)

The original dataset is a single flat table containing customer,
employee, product, supplier, category, sale, and payment information.
Details repeat when a receipt contains multiple products.

### First Normal Form (1NF)

**Rule:** Each field contains one atomic value, and each row can be
uniquely identified.

Each source row represents one product line in a receipt. The normalized
sale-line table uses a unique `sale_item_id`.

Example:

    sale_item_id receipt_no   product_name       quantity
  -------------- ------------ ---------------- ----------
               1 RCP-00003    Toothbrush                5
               2 RCP-00003    Cooking Oil 3L            6
               3 RCP-00003    Goat Meat 1kg             1

A receipt number can repeat in the sale-line data because one receipt
can contain multiple products.

### Second Normal Form (2NF)

**Rule:** The table must be in 1NF, and every non-key attribute must
depend on the whole candidate key, not just part of it.

Separate information into entities:

-   Customer details are stored in `CUSTOMER`.
-   Employee details are stored in `EMPLOYEE`.
-   Product details are stored in `PRODUCT`.
-   Receipt-level details are stored in `SALE`.
-   Purchased products, quantities, and transaction prices are stored in
    `SALE_ITEM`.

### Third Normal Form (3NF)

**Rule:** The table must be in 2NF, and non-key attributes must depend
on the key, the whole key, and nothing but the key. Non-key attributes
should not depend transitively on other non-key attributes.

For example:

-   Category details are stored in `CATEGORY` and referenced by
    `category_id` in `PRODUCT`.
-   Supplier details are stored in `SUPPLIER` and referenced by
    `supplier_id` in `PRODUCT`.
-   Customer and employee details are stored separately and referenced
    by IDs in `SALE`.
-   Payment information is stored in `PAYMENT`.

## 4. Final Normalized Database Structure

The project uses eight main relational tables.

  -----------------------------------------------------------------------
  Table                   Primary key             Important attributes
                                                  and foreign keys
  ----------------------- ----------------------- -----------------------
  `CUSTOMER`              `customer_id`           `full_name`, `phone`,
                                                  `email`, `city`

  `EMPLOYEE`              `employee_id`           `full_name`, `role`

  `CATEGORY`              `category_id`           `category_name`,
                                                  `description`

  `SUPPLIER`              `supplier_id`           `supplier_name`,
                                                  `phone`, `email`

  `PRODUCT`               `product_id`            `product_name`,
                                                  `category_id` (FK),
                                                  `supplier_id` (FK),
                                                  `unit_price`

  `SALE`                  `sale_id`               `receipt_no`,
                                                  `customer_id` (FK),
                                                  `employee_id` (FK),
                                                  `sale_date`, `status`

  `SALE_ITEM`             `sale_item_id`          `sale_id` (FK),
                                                  `product_id` (FK),
                                                  `quantity`,
                                                  `unit_price`

  `PAYMENT`               `payment_id`            `sale_id` (FK),
                                                  `amount`, `method`,
                                                  `payment_date`
  -----------------------------------------------------------------------

PK means Primary Key. FK means Foreign Key.

### Table Relationships

  Relationship          Type
  --------------------- -----------------------------------------
  CUSTOMER → SALE       One-to-many
  EMPLOYEE → SALE       One-to-many
  SALE → SALE_ITEM      One-to-many
  PRODUCT → SALE_ITEM   One-to-many
  CATEGORY → PRODUCT    One-to-many
  SUPPLIER → PRODUCT    One-to-many
  SALE → PAYMENT        One-to-one if each sale has one payment

`SALE_ITEM` resolves the many-to-many relationship between sales and
products. If the application later supports split payments or multiple
payment attempts, `SALE` to `PAYMENT` should be one-to-many instead.

## 5. Important Design Decisions

-   `SALE` stores one record per receipt; `SALE_ITEM` stores the
    individual products on that receipt.
-   `SALE_ITEM.unit_price` preserves the actual price charged at the
    time of the transaction, even if the product's catalog price changes
    later.
-   `PRODUCT.unit_price` represents the product's catalog price, not
    necessarily every historical transaction price.
-   The source dataset does not provide stock balances, so inventory
    quantities must not be invented.
-   A missing supplier should be represented as NULL if allowed by the
    database design.
-   Receipt-level values such as customer, cashier, date, status, and
    payment method should be checked for consistency across all rows
    with the same receipt number before loading.

## 6. Conclusion

Normalization organizes the original retail dataset into eight related
tables: `CUSTOMER`, `EMPLOYEE`, `CATEGORY`, `SUPPLIER`, `PRODUCT`,
`SALE`, `SALE_ITEM`, and `PAYMENT`.

This design reduces repeated data, improves consistency, supports
primary-key and foreign-key relationships, and provides a structured
foundation for the Retail Sales and Transaction Manager application.

The database should be considered fully normalized and ready only after
the actual Oracle table definitions, constraints, source-data
exceptions, and relationships have been verified.
