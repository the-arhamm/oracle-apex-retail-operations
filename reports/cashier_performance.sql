-- Retail Operations System
-- cashier_performance.sql
-- Sales handled per cashier in a date range.
-- Bind variables use APEX page item names.

SELECT u.full_name AS cashier_name,
       COUNT(s.sale_id)        AS orders_handled,
       SUM(s.total_amount)     AS sales_amount,
       ROUND(AVG(s.total_amount), 2) AS avg_order_value,
       NVL(r.returns_count, 0) AS returns_handled
  FROM sales s
  JOIN app_users u ON u.user_id = s.cashier_id
  LEFT JOIN (
        SELECT processed_by, COUNT(*) AS returns_count
          FROM sale_returns
         WHERE return_date BETWEEN :P22_FROM_DATE AND :P22_TO_DATE
         GROUP BY processed_by
       ) r ON r.processed_by = s.cashier_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date BETWEEN :P22_FROM_DATE AND :P22_TO_DATE
 GROUP BY u.full_name, r.returns_count
 ORDER BY sales_amount DESC;
