-- Retail Operations System
-- daily_sales_trend.sql
-- Last 30 days sales trend for the dashboard chart.
-- Days with no sales still appear, with zero values.

WITH days AS (
    SELECT TRUNC(SYSDATE) - LEVEL + 1 AS sales_day
      FROM dual
   CONNECT BY LEVEL <= 30
)
SELECT d.sales_day,
       TO_CHAR(d.sales_day, 'Dy DD Mon') AS day_label,
       COUNT(s.sale_id)                  AS order_count,
       NVL(SUM(s.total_amount), 0)       AS sales_amount,
       NVL(ROUND(AVG(s.total_amount), 2), 0) AS avg_order_value
  FROM days d
  LEFT JOIN sales s
         ON TRUNC(s.sale_date) = d.sales_day
        AND s.status = 'COMPLETED'
 GROUP BY d.sales_day
 ORDER BY d.sales_day;

-- Week over week comparison. This week against last week.
SELECT CASE WHEN s.sale_date >= TRUNC(SYSDATE, 'IW')
            THEN 'This week' ELSE 'Last week' END AS period_label,
       COUNT(*)            AS order_count,
       SUM(s.total_amount) AS sales_amount
  FROM sales s
 WHERE s.status = 'COMPLETED'
   AND s.sale_date >= TRUNC(SYSDATE, 'IW') - 7
 GROUP BY CASE WHEN s.sale_date >= TRUNC(SYSDATE, 'IW')
               THEN 'This week' ELSE 'Last week' END;
