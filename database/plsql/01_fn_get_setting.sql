
CREATE OR REPLACE FUNCTION fn_get_setting (
  p_key      IN app_setting.setting_key%TYPE,
  p_default  IN app_setting.setting_value%TYPE DEFAULT NULL
) RETURN app_setting.setting_value%TYPE IS
  v_value app_setting.setting_value%TYPE;
BEGIN
  SELECT setting_value INTO v_value FROM app_setting WHERE setting_key = UPPER(p_key);
  RETURN v_value;
EXCEPTION
  WHEN TOO_MANY_ROWS THEN
  RAISE_APPLICATION_ERROR(-20012, 'Setting "' || p_key || '" is duplicated.');
END fn_get_setting;
/
SHOW ERRORS
