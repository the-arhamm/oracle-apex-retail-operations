-- Retail Operations System
-- payment_method_summary.sql
-- Sales totals by payment method, for cash reconciliation.
-- Bind variables use APEX page item names.

-- Payment method summary for a date range.
-- Only completed sales count. Every method appears, even with
-- no sales in the range, so the report and chart stay complete.
-- The share column shows each method as a percentage of total sales.
WITH methods AS (
    SELECT 'CASH' AS payment_method FROM dual
    UNION ALL
    SELECT 'CARD' FROM dual
    UNION ALL
    SELECT 'BANK' FROM dual
)
SELECT m.payment_method,
       COUNT(s.sale_id)               AS order_count,
       NVL(SUM(s.total_amount), 0)    AS total_sales,
       NVL(SUM(s.discount), 0)        AS total_discount,
       NVL(ROUND(AVG(s.total_amount), 2), 0)
                                      AS avg_order_value,
       NVL(ROUND(NVL(SUM(s.total_amount), 0) * 100
             / NULLIF(SUM(SUM(s.total_amount)) OVER (), 0), 2), 0)
                                      AS sales_share_pct
  FROM methods m
  LEFT JOIN sales s
         ON s.payment_method = m.payment_method
        AND s.status = 'COMPLETED'
        AND s.sale_date BETWEEN :P23_FROM_DATE AND :P23_TO_DATE
 GROUP BY m.payment_method
 ORDER BY total_sales DESC;

-- Payment method totals by cashier for the same date range.
-- Helps match each cashier's cash, card and bank takings at day end.
SELECT u.full_name AS cashier,
       s.payment_method,
       COUNT(s.sale_id)            AS order_count,
       SUM(s.total_amount)         AS total_sales,
       ROUND(AVG(s.total_amount), 2) AS avg_order_value
  FROM sales s
  JOIN app_users u ON u.user_id = s.cashier_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date BETWEEN :P23_FROM_DATE AND :P23_TO_DATE
 GROUP BY u.full_name, s.payment_method
 ORDER BY u.full_name, total_sales DESC;
