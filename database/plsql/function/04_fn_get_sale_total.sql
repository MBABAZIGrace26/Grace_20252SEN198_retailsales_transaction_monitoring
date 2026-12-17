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

SELECT object_name, status FROM user_objects WHERE object_name = 'FN_GET_SALE_TOTAL';