
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED

CREATE OR REPLACE FUNCTION fn_get_setting (
  p_key      IN app_setting.setting_key%TYPE,
  p_default  IN app_setting.setting_value%TYPE DEFAULT NULL
) RETURN app_setting.setting_value%TYPE IS
  v_value app_setting.setting_value%TYPE;
BEGIN
  SELECT setting_value INTO v_value FROM app_setting WHERE setting_key = UPPER(p_key);
  RETURN v_value;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    IF p_default IS NOT NULL THEN
      RETURN p_default;
    END IF;
    RAISE_APPLICATION_ERROR(-20010, 'Setting "' || p_key || '" does not exist.');
END fn_get_setting;
/
SHOW ERRORS


CREATE OR REPLACE FUNCTION fn_normalize_phone (
  p_phone IN VARCHAR2
) RETURN customer.phone%TYPE DETERMINISTIC IS
  v_phone VARCHAR2(100);
BEGIN
  v_phone := REGEXP_REPLACE(p_phone, '[^0-9+]', '');
  IF v_phone LIKE '+250%' THEN
    v_phone := '0' || SUBSTR(v_phone, 5);
  ELSIF v_phone LIKE '250%' AND LENGTH(v_phone) = 12 THEN
    v_phone := '0' || SUBSTR(v_phone, 4);
  END IF;
  IF v_phone IS NULL OR NOT REGEXP_LIKE(v_phone, '^\+?[0-9]{9,15}$') THEN
    RAISE_APPLICATION_ERROR(-20011, 'Invalid phone number: use 9 to 15 digits, optionally starting with +.');
  END IF;
  RETURN v_phone;
END fn_normalize_phone;
/
SHOW ERRORS


CREATE OR REPLACE FUNCTION fn_check_stock (
  p_product_id IN product.product_id%TYPE,
  p_quantity   IN product.stock_qty%TYPE
) RETURN VARCHAR2 IS
  v_stock product.stock_qty%TYPE;
BEGIN
  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RETURN 'N';
  END IF;
  SELECT stock_qty INTO v_stock FROM product WHERE product_id = p_product_id;
  RETURN CASE WHEN v_stock >= p_quantity THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 'N';   -- unknown product: nothing can be sold
END fn_check_stock;
/
SHOW ERRORS


CREATE OR REPLACE FUNCTION fn_get_sale_total (
  p_sale_id IN sale.sale_id%TYPE
) RETURN NUMBER IS
  v_exists NUMBER;
  v_total  NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_exists FROM sale WHERE sale_id = p_sale_id;
  IF v_exists = 0 THEN
    RAISE_APPLICATION_ERROR(-20004, 'Sale ' || p_sale_id || ' does not exist.');
  END IF;
  SELECT NVL(SUM(quantity * unit_price), 0) INTO v_total FROM sale_item WHERE sale_id = p_sale_id;
  RETURN v_total;
END fn_get_sale_total;
/
SHOW ERRORS


CREATE OR REPLACE PACKAGE pkg_retail_ops AS
  c_tier_bronze CONSTANT VARCHAR2(10) := 'BRONZE';
  c_tier_silver CONSTANT VARCHAR2(10) := 'SILVER';
  c_tier_gold   CONSTANT VARCHAR2(10) := 'GOLD';

  -- Adds stock to a product (goods received from the supplier).
  PROCEDURE restock_product (
    p_product_id IN product.product_id%TYPE,
    p_quantity   IN product.stock_qty%TYPE
  );

 
  PROCEDURE adjust_category_prices (
    p_category_id  IN  category.category_id%TYPE,
    p_percent      IN  NUMBER,
    p_rows_updated OUT NUMBER
  );

  
  PROCEDURE low_stock_report (p_threshold IN NUMBER DEFAULT NULL);

 
  FUNCTION customer_tier (p_customer_id IN customer.customer_id%TYPE) RETURN VARCHAR2;
END pkg_retail_ops;
/
SHOW ERRORS


CREATE OR REPLACE PACKAGE BODY pkg_retail_ops AS

 
  c_batch_size CONSTANT PLS_INTEGER := 100;

  FUNCTION get_number_setting (p_key IN app_setting.setting_key%TYPE) RETURN NUMBER IS
  BEGIN
    RETURN TO_NUMBER(fn_get_setting(p_key));
  END get_number_setting;

  FUNCTION is_valid_percent (p_percent IN NUMBER) RETURN BOOLEAN IS
  BEGIN
    RETURN (p_percent IS NOT NULL AND p_percent <> 0
            AND ABS(p_percent) <= get_number_setting('MAX_PRICE_CHANGE_PCT'));
  END is_valid_percent;

  -- PUBLIC
  PROCEDURE restock_product (
    p_product_id IN product.product_id%TYPE,
    p_quantity   IN product.stock_qty%TYPE
  ) IS
  BEGIN
    SAVEPOINT sv_restock;
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
      RAISE_APPLICATION_ERROR(-20001, 'Quantity must be greater than zero.');
    END IF;
    UPDATE product SET stock_qty = stock_qty + p_quantity WHERE product_id = p_product_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20002, 'Product ' || p_product_id || ' does not exist.');
    END IF;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK TO sv_restock;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(-20099, 'restock_product failed: ' || SQLERRM);
  END restock_product;

  PROCEDURE adjust_category_prices (
    p_category_id  IN  category.category_id%TYPE,
    p_percent      IN  NUMBER,
    p_rows_updated OUT NUMBER
  ) IS
    CURSOR cur_cat_products (cp_category_id category.category_id%TYPE) IS
      SELECT product_id, unit_price
      FROM   product
      WHERE  category_id = cp_category_id AND status = 'ACTIVE'
      FOR UPDATE;
    TYPE t_id_tab    IS TABLE OF product.product_id%TYPE;
    TYPE t_price_tab IS TABLE OF product.unit_price%TYPE;
    v_ids    t_id_tab;
    v_prices t_price_tab;
    v_exists NUMBER;
  BEGIN
    SAVEPOINT sv_adjust_prices;
    p_rows_updated := 0;
    IF NOT is_valid_percent(p_percent) THEN
      RAISE_APPLICATION_ERROR(-20012, 'Percent must be non-zero and within +/-' || fn_get_setting('MAX_PRICE_CHANGE_PCT') || '.');
    END IF;
    SELECT COUNT(*) INTO v_exists FROM category WHERE category_id = p_category_id;
    IF v_exists = 0 THEN
      RAISE_APPLICATION_ERROR(-20013, 'Category ' || p_category_id || ' does not exist.');
    END IF;

    OPEN cur_cat_products(p_category_id);
    LOOP
      FETCH cur_cat_products BULK COLLECT INTO v_ids, v_prices LIMIT c_batch_size;
      EXIT WHEN v_ids.COUNT = 0;
      FOR i IN 1 .. v_ids.COUNT LOOP
        v_prices(i) := ROUND(v_prices(i) * (1 + p_percent / 100), 2);
      END LOOP;
      FORALL i IN 1 .. v_ids.COUNT
        UPDATE product SET unit_price = v_prices(i) WHERE product_id = v_ids(i);
      p_rows_updated := p_rows_updated + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_cat_products;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_cat_products%ISOPEN THEN CLOSE cur_cat_products; END IF;
      ROLLBACK TO sv_adjust_prices;
      p_rows_updated := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(-20099, 'adjust_category_prices failed: ' || SQLERRM);
  END adjust_category_prices;

  PROCEDURE low_stock_report (p_threshold IN NUMBER DEFAULT NULL) IS
    v_threshold NUMBER;
    CURSOR cur_low_stock (cp_threshold NUMBER) IS
      SELECT p.product_name, c.category_name, p.stock_qty
      FROM   product p JOIN category c ON c.category_id = p.category_id
      WHERE  p.status = 'ACTIVE' AND p.stock_qty <= cp_threshold
      ORDER  BY p.stock_qty, p.product_name;
    v_name  product.product_name%TYPE;
    v_cat   category.category_name%TYPE;
    v_stock product.stock_qty%TYPE;
  BEGIN
    v_threshold := NVL(p_threshold, get_number_setting('LOW_STOCK_THRESHOLD'));
    DBMS_OUTPUT.PUT_LINE('LOW STOCK REPORT (stock <= ' || v_threshold || ')');
    OPEN cur_low_stock(v_threshold);
    LOOP
      FETCH cur_low_stock INTO v_name, v_cat, v_stock;
      EXIT WHEN cur_low_stock%NOTFOUND;
      DBMS_OUTPUT.PUT_LINE(cur_low_stock%ROWCOUNT || '. ' || v_name || ' [' || v_cat || '] stock=' || v_stock);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Products listed: ' || cur_low_stock%ROWCOUNT);
    CLOSE cur_low_stock;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_low_stock%ISOPEN THEN CLOSE cur_low_stock; END IF;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(-20099, 'low_stock_report failed: ' || SQLERRM);
  END low_stock_report;

  FUNCTION customer_tier (p_customer_id IN customer.customer_id%TYPE) RETURN VARCHAR2 IS
    v_exists NUMBER;
    v_spent  NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_exists FROM customer WHERE customer_id = p_customer_id;
    IF v_exists = 0 THEN
      RAISE_APPLICATION_ERROR(-20014, 'Customer ' || p_customer_id || ' does not exist.');
    END IF;
    SELECT NVL(SUM(si.quantity * si.unit_price), 0) INTO v_spent
    FROM   sale s JOIN sale_item si ON si.sale_id = s.sale_id
    WHERE  s.customer_id = p_customer_id AND s.status = 'COMPLETED';
    RETURN CASE
             WHEN v_spent >= get_number_setting('TIER_GOLD_MIN')   THEN c_tier_gold
             WHEN v_spent >= get_number_setting('TIER_SILVER_MIN') THEN c_tier_silver
             ELSE c_tier_bronze
           END;
  END customer_tier;

END pkg_retail_ops;
/
SHOW ERRORS


CREATE OR REPLACE PROCEDURE sp_add_customer (
  p_full_name    IN  customer.full_name%TYPE,
  p_phone        IN  VARCHAR2,
  p_email        IN  customer.email%TYPE DEFAULT NULL,
  p_city         IN  customer.city%TYPE  DEFAULT NULL,
  p_customer_id  OUT customer.customer_id%TYPE
) IS
  v_phone customer.phone%TYPE;
BEGIN
  SAVEPOINT sv_add_customer;
  p_customer_id := NULL;
  IF p_full_name IS NULL OR TRIM(p_full_name) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20017, 'Customer name is required.');
  END IF;
  v_phone := fn_normalize_phone(p_phone);
  INSERT INTO customer (full_name, phone, email, city)
  VALUES (INITCAP(TRIM(p_full_name)), v_phone, LOWER(TRIM(p_email)), TRIM(p_city))
  RETURNING customer_id INTO p_customer_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sv_add_customer;
    p_customer_id := NULL;
    RAISE_APPLICATION_ERROR(-20005, 'A customer with this phone number or e-mail already exists.');
  WHEN OTHERS THEN
    ROLLBACK TO sv_add_customer;
    p_customer_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_add_customer failed: ' || SQLERRM);
END sp_add_customer;
/
SHOW ERRORS



CREATE OR REPLACE PROCEDURE sp_create_sale (
  p_receipt_no   IN  sale.receipt_no%TYPE,
  p_customer_id  IN  sale.customer_id%TYPE,
  p_employee_id  IN  sale.employee_id%TYPE,
  p_sale_date    IN  sale.sale_date%TYPE DEFAULT SYSDATE,
  p_sale_id      OUT sale.sale_id%TYPE
) IS
  v_count NUMBER;
BEGIN
  SAVEPOINT sv_create_sale;
  p_sale_id := NULL;
  IF p_receipt_no IS NULL OR TRIM(p_receipt_no) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20017, 'Receipt number is required.');
  END IF;
  SELECT COUNT(*) INTO v_count FROM customer WHERE customer_id = p_customer_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Customer ' || p_customer_id || ' does not exist.'); END IF;
  SELECT COUNT(*) INTO v_count FROM employee WHERE employee_id = p_employee_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Employee ' || p_employee_id || ' does not exist.'); END IF;

  INSERT INTO sale (receipt_no, customer_id, employee_id, sale_date)
  VALUES (TRIM(p_receipt_no), p_customer_id, p_employee_id, NVL(p_sale_date, SYSDATE))
  RETURNING sale_id INTO p_sale_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sv_create_sale;
    p_sale_id := NULL;
    RAISE_APPLICATION_ERROR(-20005, 'Receipt ' || p_receipt_no || ' already exists.');
  WHEN OTHERS THEN
    ROLLBACK TO sv_create_sale;
    p_sale_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_create_sale failed: ' || SQLERRM);
END sp_create_sale;
/
SHOW ERRORS


CREATE OR REPLACE PROCEDURE sp_add_sale_item (
  p_sale_id     IN  sale.sale_id%TYPE,
  p_product_id  IN  product.product_id%TYPE,
  p_quantity    IN  sale_item.quantity%TYPE,
  p_line_total  OUT NUMBER
) IS
  v_sale_status     sale.status%TYPE;
  v_price           product.unit_price%TYPE;
  v_stock           product.stock_qty%TYPE;
  v_product_status  product.status%TYPE;
  v_line_exists     NUMBER;
BEGIN
  SAVEPOINT sv_add_sale_item;
  p_line_total := NULL;
  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Quantity must be greater than zero.');
  END IF;

  BEGIN
    SELECT status INTO v_sale_status FROM sale WHERE sale_id = p_sale_id FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20004, 'Sale ' || p_sale_id || ' does not exist.');
  END;
  IF v_sale_status <> 'COMPLETED' THEN
    RAISE_APPLICATION_ERROR(-20006, 'Sale ' || p_sale_id || ' is ' || v_sale_status || ' and cannot be changed.');
  END IF;

  BEGIN
    SELECT unit_price, stock_qty, status INTO v_price, v_stock, v_product_status
    FROM   product WHERE product_id = p_product_id FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20002, 'Product ' || p_product_id || ' does not exist.');
  END;
  IF v_product_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20007, 'Product ' || p_product_id || ' is discontinued.');
  END IF;
  IF v_stock < p_quantity THEN
    RAISE_APPLICATION_ERROR(-20003, 'Not enough stock for product ' || p_product_id || ': requested ' || p_quantity || ', available ' || v_stock || '.');
  END IF;

  SELECT COUNT(*) INTO v_line_exists FROM sale_item WHERE sale_id = p_sale_id AND product_id = p_product_id;
  IF v_line_exists > 0 THEN
    SELECT unit_price INTO v_price FROM sale_item WHERE sale_id = p_sale_id AND product_id = p_product_id;
    UPDATE sale_item SET quantity = quantity + p_quantity
    WHERE  sale_id = p_sale_id AND product_id = p_product_id;
  ELSE
    INSERT INTO sale_item (sale_id, product_id, quantity, unit_price)
    VALUES (p_sale_id, p_product_id, p_quantity, v_price);
  END IF;

  UPDATE product SET stock_qty = stock_qty - p_quantity WHERE product_id = p_product_id;
  p_line_total := p_quantity * v_price;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sv_add_sale_item;
    p_line_total := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_add_sale_item failed: ' || SQLERRM);
END sp_add_sale_item;
/
SHOW ERRORS


CREATE OR REPLACE PROCEDURE sp_record_payment (
  p_sale_id  IN     payment.sale_id%TYPE,
  p_method   IN     payment.method%TYPE,
  p_amount   IN OUT payment.amount%TYPE
) IS
  e_check_violated EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
  v_total       NUMBER;
  v_sale_status sale.status%TYPE;
  v_paid        NUMBER;
  v_amount_in   payment.amount%TYPE := p_amount;
BEGIN
  SAVEPOINT sv_record_payment;
  IF p_method IS NULL OR TRIM(p_method) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20016, 'Payment method is required.');
  END IF;
  v_total := fn_get_sale_total(p_sale_id);              -- raises -20004 if the sale does not exist
  SELECT status INTO v_sale_status FROM sale WHERE sale_id = p_sale_id FOR UPDATE;
  IF v_sale_status <> 'COMPLETED' THEN
    RAISE_APPLICATION_ERROR(-20006, 'Sale ' || p_sale_id || ' is ' || v_sale_status || ' and cannot be paid.');
  END IF;
  IF v_total = 0 THEN
    RAISE_APPLICATION_ERROR(-20008, 'Sale ' || p_sale_id || ' has no items to pay.');
  END IF;
  SELECT COUNT(*) INTO v_paid FROM payment WHERE sale_id = p_sale_id;
  IF v_paid > 0 THEN
    RAISE_APPLICATION_ERROR(-20005, 'Sale ' || p_sale_id || ' is already paid.');
  END IF;

  IF p_amount IS NULL THEN
    p_amount := v_total;
  ELSIF p_amount <> v_total THEN
    RAISE_APPLICATION_ERROR(-20009, 'Payment amount ' || p_amount || ' does not match the sale total ' || v_total || '.');
  END IF;

  INSERT INTO payment (sale_id, amount, method) VALUES (p_sale_id, p_amount, UPPER(TRIM(p_method)));
EXCEPTION
  WHEN e_check_violated THEN
    ROLLBACK TO sv_record_payment;
    p_amount := v_amount_in;
    RAISE_APPLICATION_ERROR(-20015, 'Payment rejected: method must be CASH, CARD or MOBILE_MONEY and the amount must be positive.');
  WHEN OTHERS THEN
    ROLLBACK TO sv_record_payment;
    p_amount := v_amount_in;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_record_payment failed: ' || SQLERRM);
END sp_record_payment;
/
SHOW ERRORS


CREATE OR REPLACE PROCEDURE sp_cancel_sale (
  p_sale_id         IN  sale.sale_id%TYPE,
  p_items_restored  OUT NUMBER
) IS
  v_status sale.status%TYPE;
  CURSOR cur_sale_items IS
    SELECT product_id, quantity FROM sale_item WHERE sale_id = p_sale_id;
BEGIN
  SAVEPOINT sv_cancel_sale;
  p_items_restored := 0;
  BEGIN
    SELECT status INTO v_status FROM sale WHERE sale_id = p_sale_id FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20004, 'Sale ' || p_sale_id || ' does not exist.');
  END;
  IF v_status <> 'COMPLETED' THEN
    RAISE_APPLICATION_ERROR(-20006, 'Only completed sales can be cancelled; sale ' || p_sale_id || ' is ' || v_status || '.');
  END IF;

  FOR r_item IN cur_sale_items LOOP
    UPDATE product SET stock_qty = stock_qty + r_item.quantity WHERE product_id = r_item.product_id;
    p_items_restored := p_items_restored + 1;
  END LOOP;
  UPDATE sale SET status = 'CANCELLED' WHERE sale_id = p_sale_id;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sv_cancel_sale;
    p_items_restored := 0;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_cancel_sale failed: ' || SQLERRM);
END sp_cancel_sale;
/
SHOW ERRORS

PROMPT ===== recompile tst_record =====
ALTER PROCEDURE tst_record COMPILE;
SHOW ERRORS


SELECT object_type, object_name, status FROM user_objects
WHERE  object_type IN ('PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY') ORDER BY 1, 2;

SELECT name, type, line, text FROM user_errors ORDER BY name, sequence;