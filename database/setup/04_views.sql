CREATE OR REPLACE VIEW vw_sale_details AS
SELECT
    s.receipt_no,
    s.sale_date,
    s.status AS sale_status,
    c.full_name AS customer,
    e.full_name AS cashier,
    p.product_name,
    cat.category_name,
    si.quantity,
    si.unit_price,
    si.quantity * si.unit_price AS line_total
FROM sale s
JOIN customer c
    ON c.customer_id = s.customer_id
JOIN employee e
    ON e.employee_id = s.employee_id
JOIN sale_item si
    ON si.sale_id = s.sale_id
JOIN product p
    ON p.product_id = si.product_id
JOIN category cat
    ON cat.category_id = p.category_id
WITH READ ONLY;
SELECT * FROM vw_sale_details
FETCH FIRST 10 ROWS ONLY;