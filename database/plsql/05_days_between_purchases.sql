
       LAG(s.sale_date)  OVER (PARTITION BY s.customer_id ORDER BY s.sale_date) AS previous_purchase,
       TRUNC(s.sale_date) - TRUNC(LAG(s.sale_date) OVER (PARTITION BY s.customer_id ORDER BY s.sale_date)) AS days_since_previous,
       LEAD(s.sale_date) OVER (PARTITION BY s.customer_id ORDER BY s.sale_date) AS next_purchase
FROM   sale s JOIN customer c ON c.customer_id = s.customer_id
WHERE  s.status = 'COMPLETED'
ORDER  BY c.full_name, s.sale_date;
