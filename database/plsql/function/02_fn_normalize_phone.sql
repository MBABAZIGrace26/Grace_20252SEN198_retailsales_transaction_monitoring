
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
