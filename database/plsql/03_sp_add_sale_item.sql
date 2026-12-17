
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