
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