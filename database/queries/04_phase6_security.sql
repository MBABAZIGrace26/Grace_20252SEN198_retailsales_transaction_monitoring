.

CREATE ROLE rsm_employee_clerk;

-- The database trigger still enforces the weekday/holiday restriction.
GRANT SELECT, INSERT, UPDATE, DELETE ON employee TO rsm_employee_clerk;
GRANT SELECT ON holidays TO rsm_employee_clerk;


SELECT grantee, privilege, table_name
FROM user_tab_privs_made
WHERE grantee='RSM_EMPLOYEE_CLERK'
ORDER BY table_name, privilege;

