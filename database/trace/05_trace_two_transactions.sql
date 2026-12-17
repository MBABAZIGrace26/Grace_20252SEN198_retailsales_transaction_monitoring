

SET TIMING ON;
SET LINESIZE 200;

PROMPT === TRANSACTION A: single-sale lookup ===
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'PH6_TXN_A';
ALTER SESSION SET SQL_TRACE = TRUE;

SELECT s.sale_id, s.receipt_no, s.sale_date, s.status,
       c.full_name AS customer_name, e.full_name AS employee_name
FROM sale s
JOIN customer c ON c.customer_id = s.customer_id
JOIN employee e ON e.employee_id = s.employee_id
WHERE s.sale_id = (SELECT MIN(sale_id) FROM sale);

ALTER SESSION SET SQL_TRACE = FALSE;

PROMPT === TRANSACTION B: grouped sales summary ===
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'PH6_TXN_B';
ALTER SESSION SET SQL_TRACE = TRUE;







SELECT
    (SELECT COUNT(*) FROM phase6_control) AS control_rows,
    (SELECT COUNT(*) FROM phase6_audit_log) AS audit_rows,
    (SELECT COUNT(*) FROM holidays) AS holiday_rows
FROM dual;

INSERT INTO phase6_control (control_id, test_date)
VALUES (1, NULL);

COMMIT;
SELECT control_id, test_date
FROM phase6_control;


SELECT
    fn_phase6_effective_date() AS effective_date,
    TO_CHAR(fn_phase6_effective_date(), 'DAY') AS day_name
FROM dual;



SELECT TRUNC(s.sale_date,'MM') AS sales_month,
       p.product_name,
       SUM(si.quantity) AS units_sold,
       SUM(si.quantity * si.unit_price) AS revenue
FROM sale s
JOIN sale_item si ON si.sale_id = s.sale_id
JOIN product p ON p.product_id = si.product_id
GROUP BY TRUNC(s.sale_date,'MM'), p.product_name
ORDER BY sales_month, revenue DESC;



ALTER SESSION SET SQL_TRACE = FALSE;

PROMPT === Current session trace file location (check after each trace) ===
SELECT value
FROM v$diag_info
WHERE name='Default Trace File';


