CREATE OR REPLACE VIEW vw_daily_sales AS
SELECT TRUNC(s.sale_date)            AS sale_day,
       SUM(si.quantity * si.unit_price) AS revenue
FROM   sale s
JOIN   sale_item si ON si.sale_id = s.sale_id
WHERE  s.status = 'COMPLETED'
GROUP  BY TRUNC(s.sale_date);

CREATE OR REPLACE VIEW vw_customer_spending AS
SELECT c.customer_id,
       c.full_name,
       COUNT(DISTINCT s.sale_id)                  AS purchases,
       NVL(SUM(si.quantity * si.unit_price), 0)   AS total_spent
FROM   customer c
LEFT JOIN sale s       ON s.customer_id = c.customer_id AND s.status = 'COMPLETED'
LEFT JOIN sale_item si ON si.sale_id = s.sale_id
GROUP  BY c.customer_id, c.full_name;


CREATE OR REPLACE VIEW vw_daily_sales AS
SELECT TRUNC(s.sale_date)               AS sale_day,
       SUM(si.quantity * si.unit_price) AS revenue
FROM   sale s
JOIN   sale_item si ON si.sale_id = s.sale_id
WHERE  s.status = 'COMPLETED'
GROUP  BY TRUNC(s.sale_date);


SELECT sale_day, daily_revenue,
       SUM(daily_revenue) OVER (PARTITION BY TRUNC(sale_day, 'MM') ORDER BY sale_day
                                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS month_to_date,
       ROUND(AVG(daily_revenue) OVER (ORDER BY sale_day RANGE BETWEEN INTERVAL '6' DAY PRECEDING AND CURRENT ROW), 2) AS moving_avg_7_days
FROM  (SELECT sale_day, revenue AS daily_revenue FROM vw_daily_sales)
ORDER BY sale_day;


SELECT view_name FROM user_views ORDER BY 1;
SELECT column_name, data_type FROM user_tab_columns WHERE table_name = 'YOUR_VIEW_NAME' ORDER BY column_id;

SELECT view_name FROM user_views ORDER BY 1;