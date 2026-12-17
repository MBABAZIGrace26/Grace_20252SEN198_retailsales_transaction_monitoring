
CREATE TABLE test_result (
  test_id          VARCHAR2(20),
  subprogram       VARCHAR2(40),
  description      VARCHAR2(200),
  expected_result  VARCHAR2(200),
  actual_result    VARCHAR2(200),
  status           VARCHAR2(4),
  tested_at        DATE DEFAULT SYSDATE
) TABLESPACE retail_data;

CREATE OR REPLACE PROCEDURE tst_record (
  p_id IN VARCHAR2, p_sub IN VARCHAR2, p_desc IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO test_result (test_id, subprogram, description, expected_result, actual_result, status)
  VALUES (p_id, p_sub, p_desc, p_expected, p_actual,
          CASE WHEN NVL(p_expected,'~') = NVL(p_actual,'~') THEN 'PASS' ELSE 'FAIL' END);
  COMMIT;
END tst_record;
/
SHOW ERRORS



SHOW USER
SHOW CON_NAME
SELECT tablespace_name FROM user_tablespaces;
SELECT table_name FROM user_tables WHERE table_name = 'TEST_RESULT';


