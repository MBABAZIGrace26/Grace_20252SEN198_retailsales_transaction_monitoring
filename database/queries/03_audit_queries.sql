
SET LINESIZE 220;
SET PAGESIZE 100;

-- All attempts
SELECT audit_id, event_time, db_user, table_name,
       operation, result, message
FROM phase6_audit_log
ORDER BY audit_id DESC;

-- Denied attempts only
SELECT audit_id, event_time, db_user, table_name,
       operation, result, message
FROM phase6_audit_log
WHERE result='DENIED'
ORDER BY audit_id DESC;

-- Count by operation and result
SELECT table_name, operation, result, COUNT(*) attempts
FROM phase6_audit_log
GROUP BY table_name, operation, result
ORDER BY table_name, operation, result;
