-- Retail Operations System
-- top_selling_products_this_month.sql
-- Top selling products in the current calendar month.
-- Demonstration schema with fictional sample data. No company data.
-- This is a current month report. The vw_top_products view in
-- database/04_views.sql covers all completed sales, with no month filter.

-- Top 10 products this month by revenue.
-- Only completed sales count. The share column shows each product
-- as a percentage of this month's product revenue.
SELECT p.sku,
       p.product_name,
       c.category_name,
       COUNT(DISTINCT s.sale_id) AS order_count,
       SUM(si.quantity)          AS qty_sold,
       SUM(si.line_total)        AS revenue,
       ROUND(SUM(si.line_total) * 100
             / NULLIF(SUM(SUM(si.line_total)) OVER (), 0), 2)
                                 AS revenue_share_pct
  FROM sale_items si
  JOIN sales s      ON s.sale_id = si.sale_id
  JOIN products p   ON p.product_id = si.product_id
  JOIN categories c ON c.category_id = p.category_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date >= TRUNC(SYSDATE, 'MM')
   AND s.sale_date < ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1)
 GROUP BY p.sku, p.product_name, c.category_name
 ORDER BY revenue DESC, qty_sold DESC
 FETCH FIRST 10 ROWS ONLY;
