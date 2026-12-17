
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
