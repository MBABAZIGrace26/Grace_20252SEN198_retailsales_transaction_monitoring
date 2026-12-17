
SET LINESIZE 200
COL object_name FORMAT A30
SELECT object_type, object_name, status, TO_CHAR(last_ddl_time,'YYYY-MM-DD HH24:MI:SS') AS compiled_at
FROM   user_objects
WHERE  object_type IN ('PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY')
ORDER  BY object_type, object_name;

SELECT COUNT(*) AS invalid_objects FROM user_objects
WHERE  object_type IN ('PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY') AND status <> 'VALID';

SELECT name, type, line, position, text FROM user_errors ORDER BY name, sequence;   -- must return no rows
SELECT SYSDATE FROM dual;
