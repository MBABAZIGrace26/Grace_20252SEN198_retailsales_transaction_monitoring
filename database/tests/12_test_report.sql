
SET LINESIZE 250 PAGESIZE 100
COL test_id FORMAT A8
COL subprogram FORMAT A24
COL description FORMAT A52
COL expected_result FORMAT A28
COL actual_result FORMAT A28
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
SELECT test_id, subprogram, description, expected_result, actual_result, status FROM test_result ORDER BY test_id;
SELECT TO_CHAR(COUNT(*))                                       AS total,
       TO_CHAR(SUM(CASE WHEN status='PASS' THEN 1 ELSE 0 END)) AS passed,
       TO_CHAR(SUM(CASE WHEN status='FAIL' THEN 1 ELSE 0 END)) AS failed
FROM   test_result;


SELECT COUNT(*) AS total_rows, COUNT(DISTINCT test_id) AS distinct_tests FROM test_result;
SELECT test_id, COUNT(*) AS times FROM test_result GROUP BY test_id HAVING COUNT(*) > 1 ORDER BY test_id;
SELECT test_id, COUNT(*) AS runs FROM test_result GROUP BY test_id HAVING COUNT(*) > 1 ORDER BY test_id;


       
       
