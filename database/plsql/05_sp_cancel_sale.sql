-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 05_sp_cancel_sale.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- Cancels a completed sale and puts every line's quantity back into stock, as one unit. No COMMIT.
-- OUT: p_items_restored = number of lines returned to stock. The payment row is kept as history.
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
