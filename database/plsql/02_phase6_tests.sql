
SET SERVEROUTPUT ON;
SET FEEDBACK ON;

-- Find the next month and a Saturday in that month for a test holiday.
DECLARE
    v_month_start DATE := ADD_MONTHS(TRUNC(SYSDATE,'MM'),1);
    v_saturday DATE;
BEGIN
    -- Find first Saturday on/after first day of next month.
    v_saturday := v_month_start
        + MOD(5 - (TRUNC(v_month_start) - TRUNC(v_month_start,'IW')) + 7, 7);

    DBMS_OUTPUT.PUT_LINE('Upcoming month starts: ' ||
                         TO_CHAR(v_month_start,'YYYY-MM-DD'));
    DBMS_OUTPUT.PUT_LINE('Selected holiday test date: ' ||
                         TO_CHAR(v_saturday,'YYYY-MM-DD'));
    DBMS_OUTPUT.PUT_LINE('Day: ' ||
                         TO_CHAR(v_saturday,'DAY',
                         'NLS_DATE_LANGUAGE=ENGLISH'));
    MERGE INTO holidays h
    USING (SELECT v_saturday holiday_date FROM dual) d
       ON (h.holiday_date = d.holiday_date)
    WHEN NOT MATCHED THEN
      INSERT (holiday_date, holiday_name)
      VALUES (d.holiday_date, 'PHASE VI TEST HOLIDAY');
END;
/
COMMIT;


DECLARE
    v_month_start DATE := ADD_MONTHS(TRUNC(SYSDATE,'MM'),1);
    v_saturday DATE;
    v_monday DATE;
    v_employee_id NUMBER;
    v_name VARCHAR2(100) := 'PHASE VI TEST EMPLOYEE';
    PROCEDURE try_action(p_label VARCHAR2, p_sql VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_sql;
        DBMS_OUTPUT.PUT_LINE(p_label || ' => COMPLETED (expected outcome depends on test date)');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(p_label || ' => BLOCKED/ERROR: ' || SQLERRM);
    END;
BEGIN
    -- Determine next month's first Saturday using ISO weekday (Monday=1...Sunday=7).
    v_saturday := v_month_start +
        MOD(5 - (TRUNC(v_month_start) - TRUNC(v_month_start,'IW')) + 7, 7);
    v_monday := v_month_start +
        MOD(0 - (TRUNC(v_month_start) - TRUNC(v_month_start,'IW')) + 7, 7);

    DBMS_OUTPUT.PUT_LINE('Test Monday: ' || TO_CHAR(v_monday,'YYYY-MM-DD'));
    DBMS_OUTPUT.PUT_LINE('Test Saturday holiday: ' || TO_CHAR(v_saturday,'YYYY-MM-DD'));

    -- A. Weekend INSERT should be allowed when the Saturday is not a holiday.
    DELETE FROM holidays WHERE holiday_date = v_saturday;
    UPDATE phase6_control SET test_date = v_saturday WHERE control_id = 1;

    BEGIN
        INSERT INTO employee(full_name, role, hire_date)
        VALUES (v_name, 'CASHIER', v_saturday)
        RETURNING employee_id INTO v_employee_id;
        DBMS_OUTPUT.PUT_LINE('WEEKEND INSERT => ALLOWED; employee_id=' || v_employee_id);
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('WEEKEND INSERT => FAILED: ' || SQLERRM);
    END;

    -- B. Weekday INSERT, UPDATE and DELETE should all be denied.
    UPDATE phase6_control SET test_date = v_monday WHERE control_id = 1;

    try_action('WEEKDAY INSERT',
      'INSERT INTO employee(full_name, role, hire_date) ' ||
      'VALUES (''PHASE VI WEEKDAY TEST'',''CASHIER'',DATE ''' ||
      TO_CHAR(v_monday,'YYYY-MM-DD') || ''')');

    IF v_employee_id IS NOT NULL THEN
        try_action('WEEKDAY UPDATE',
          'UPDATE employee SET role=''SUPERVISOR'' WHERE employee_id=' ||
          TO_CHAR(v_employee_id));
        try_action('WEEKDAY DELETE',
          'DELETE FROM employee WHERE employee_id=' ||
          TO_CHAR(v_employee_id));
    END IF;

    -- C. Holiday INSERT on a Saturday should be denied.
    MERGE INTO holidays h
    USING (SELECT v_saturday holiday_date FROM dual) d
       ON (h.holiday_date = d.holiday_date)
    WHEN NOT MATCHED THEN
      INSERT (holiday_date, holiday_name)
      VALUES (d.holiday_date, 'PHASE VI TEST HOLIDAY');
    UPDATE phase6_control SET test_date = v_saturday WHERE control_id = 1;

    try_action('HOLIDAY INSERT',
      'INSERT INTO employee(full_name, role, hire_date) ' ||
      'VALUES (''PHASE VI HOLIDAY TEST'',''CASHIER'',DATE ''' ||
      TO_CHAR(v_saturday,'YYYY-MM-DD') || ''')');

    -- Restore real-date operation. Do not leave test override enabled.
    UPDATE phase6_control SET test_date = NULL WHERE control_id = 1;
    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Test-date override reset to NULL.');
EXCEPTION
    WHEN OTHERS THEN
        UPDATE phase6_control SET test_date = NULL WHERE control_id = 1;
        COMMIT;
        RAISE;
END;
/



CREATE OR REPLACE FUNCTION fn_phase6_effective_date
RETURN DATE
AUTHID DEFINER
IS
    v_date DATE;
BEGIN
    SELECT NVL(test_date, TRUNC(SYSDATE))
    INTO v_date
    FROM phase6_control
    WHERE control_id = 1;

    RETURN TRUNC(v_date);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN TRUNC(SYSDATE);
END;
/



CREATE OR REPLACE FUNCTION fn_phase6_is_restricted_day (
    p_check_date IN DATE
) RETURN VARCHAR2
AUTHID DEFINER
IS
    v_day VARCHAR2(3);
    v_holiday_count PLS_INTEGER;
BEGIN
    IF p_check_date IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'A date is required for the restriction check.'
        );
    END IF;

    v_day := UPPER(
        TO_CHAR(
            TRUNC(p_check_date),
            'DY',
            'NLS_DATE_LANGUAGE=ENGLISH'
        )
    );

    IF v_day IN ('MON','TUE','WED','THU','FRI') THEN
        RETURN 'Y';
    END IF;

    SELECT COUNT(*)
    INTO v_holiday_count
    FROM holidays
    WHERE holiday_date >= TRUNC(p_check_date)
      AND holiday_date < TRUNC(p_check_date) + 1;

    IF v_holiday_count > 0 THEN
        RETURN 'Y';
    END IF;

    RETURN 'N';
END;
/



CREATE OR REPLACE PACKAGE pkg_phase6_audit AUTHID DEFINER AS

    PROCEDURE log_attempt(
        p_table_name IN VARCHAR2,
        p_operation  IN VARCHAR2,
        p_result     IN VARCHAR2,
        p_message    IN VARCHAR2 DEFAULT NULL
    );

END pkg_phase6_audit;
/


CREATE OR REPLACE PACKAGE pkg_phase6_audit
AUTHID DEFINER
AS
    PROCEDURE log_attempt(
        p_table_name IN VARCHAR2,
        p_operation  IN VARCHAR2,
        p_result     IN VARCHAR2,
        p_message    IN VARCHAR2 DEFAULT NULL
    );
END pkg_phase6_audit;
/





CREATE OR REPLACE PACKAGE BODY pkg_phase6_audit AS

    PROCEDURE log_attempt(
        p_table_name IN VARCHAR2,
        p_operation  IN VARCHAR2,
        p_result     IN VARCHAR2,
        p_message    IN VARCHAR2 DEFAULT NULL
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO phase6_audit_log (
            db_user,
            table_name,
            operation,
            result,
            message,
            session_user,
            client_id
        )
        VALUES (
            SYS_CONTEXT('USERENV','CURRENT_USER'),
            UPPER(p_table_name),
            UPPER(p_operation),
            UPPER(p_result),
            SUBSTR(p_message,1,4000),
            SYS_CONTEXT('USERENV','SESSION_USER'),
            SYS_CONTEXT('USERENV','CLIENT_IDENTIFIER')
        );

        COMMIT;

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END log_attempt;

END pkg_phase6_audit;
/



SELECT object_name, object_type, status
FROM user_objects
WHERE object_name = 'PKG_PHASE6_AUDIT'
ORDER BY object_type;




SELECT audit_id, TO_CHAR(event_time,'YYYY-MM-DD HH24:MI:SS') event_time,
       db_user, table_name, operation, result, message
FROM phase6_audit_log
WHERE table_name IN ('EMPLOYEE','HOLIDAYS')
ORDER BY audit_id;

SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN (
    'HOLIDAYS',
    'PHASE6_CONTROL',
    'PHASE6_AUDIT_LOG',
    'FN_PHASE6_EFFECTIVE_DATE',
    'FN_PHASE6_IS_RESTRICTED_DAY',
    'PKG_PHASE6_AUDIT',
    'TRG_EMPLOYEE_PHASE6_GUARD'
)
ORDER BY object_type, object_name;



ALTER TRIGGER trg_employee_phase6_guard COMPILE;




SELECT object_name, object_type, status
FROM user_objects
WHERE object_name = 'TRG_EMPLOYEE_PHASE6_GUARD';









SELECT line, position, text
FROM user_errors
WHERE name = 'TRG_EMPLOYEE_PHASE6_GUARD'
  AND type = 'TRIGGER'
ORDER BY sequence;




SELECT control_id, test_date FROM phase6_control;

