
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
