-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 02_pkg_retail_ops_body.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
CREATE OR REPLACE PACKAGE BODY pkg_retail_ops AS

  -- PRIVATE (not visible outside the package)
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
    v_threshold NUMBER := NVL(p_threshold, get_number_setting('LOW_STOCK_THRESHOLD'));
    CURSOR cur_low_stock (cp_threshold NUMBER) IS
      SELECT p.product_name, c.category_name, p.stock_qty
      FROM   product p JOIN category c ON c.category_id = p.category_id
      WHERE  p.status = 'ACTIVE' AND p.stock_qty <= cp_threshold
      ORDER  BY p.stock_qty, p.product_name;
    v_name  product.product_name%TYPE;
    v_cat   category.category_name%TYPE;
    v_stock product.stock_qty%TYPE;
  BEGIN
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
