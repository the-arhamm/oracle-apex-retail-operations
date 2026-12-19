-- Retail Operations System
-- 04_views.sql
-- Dashboard and report views.
-- Run after 01_tables.sql.

-- One row of headline numbers for the dashboard page.
CREATE OR REPLACE VIEW vw_dashboard_kpis AS
SELECT
    (SELECT NVL(SUM(total_amount), 0)
       FROM sales
      WHERE status = 'COMPLETED'
        AND TRUNC(sale_date) = TRUNC(SYSDATE))            AS today_sales,
    (SELECT NVL(SUM(total_amount), 0)
       FROM sales
      WHERE status = 'COMPLETED'
        AND sale_date >= TRUNC(SYSDATE, 'MM'))            AS month_sales,
    (SELECT COUNT(*)
       FROM sales
      WHERE status = 'COMPLETED'
        AND TRUNC(sale_date) = TRUNC(SYSDATE))            AS today_orders,
    (SELECT NVL(SUM(total_amount), 0)
       FROM sale_returns
      WHERE TRUNC(return_date) = TRUNC(SYSDATE))          AS today_returns,
    (SELECT COUNT(*)
       FROM products
      WHERE is_active = 'Y'
        AND stock_qty <= reorder_level)                   AS low_stock_items,
    (SELECT NVL(SUM(stock_qty * cost_price), 0)
       FROM products
      WHERE is_active = 'Y')                              AS stock_value
FROM dual;

-- Products that need reordering, worst first.
CREATE OR REPLACE VIEW vw_low_stock AS
SELECT p.product_id,
       p.sku,
       p.product_name,
       c.category_name,
       s.supplier_name,
       p.stock_qty,
       p.reorder_level
  FROM products p
  JOIN categories c ON c.category_id = p.category_id
  LEFT JOIN suppliers s ON s.supplier_id = p.supplier_id
 WHERE p.is_active = 'Y'
   AND p.stock_qty <= p.reorder_level
 ORDER BY p.stock_qty - p.reorder_level;

-- Daily gross, returns and net for the daily sales report.
CREATE OR REPLACE VIEW vw_daily_sales AS
SELECT d.sale_day,
       NVL(s.gross_sales, 0)                       AS gross_sales,
       NVL(r.returns_amount, 0)                    AS returns_amount,
       NVL(s.gross_sales, 0) - NVL(r.returns_amount, 0) AS net_sales,
       NVL(s.order_count, 0)                       AS order_count
  FROM (
        SELECT TRUNC(sale_date) AS sale_day FROM sales
        UNION
        SELECT TRUNC(return_date) FROM sale_returns
       ) d
  LEFT JOIN (
        SELECT TRUNC(sale_date) AS sale_day,
               SUM(total_amount) AS gross_sales,
               COUNT(*) AS order_count
          FROM sales
         WHERE status = 'COMPLETED'
         GROUP BY TRUNC(sale_date)
       ) s ON s.sale_day = d.sale_day
  LEFT JOIN (
        SELECT TRUNC(return_date) AS return_day,
               SUM(total_amount) AS returns_amount
          FROM sale_returns
         GROUP BY TRUNC(return_date)
       ) r ON r.return_day = d.sale_day;

-- Monthly revenue trend for the dashboard chart and monthly report.
CREATE OR REPLACE VIEW vw_monthly_revenue AS
SELECT TRUNC(sale_date, 'MM') AS sale_month,
       COUNT(*)               AS order_count,
       SUM(total_amount)      AS revenue
  FROM sales
 WHERE status = 'COMPLETED'
 GROUP BY TRUNC(sale_date, 'MM');

-- Best selling products by quantity and revenue.
CREATE OR REPLACE VIEW vw_top_products AS
SELECT p.product_id,
       p.sku,
       p.product_name,
       SUM(si.quantity)   AS qty_sold,
       SUM(si.line_total) AS revenue
  FROM sale_items si
  JOIN sales s    ON s.sale_id = si.sale_id
  JOIN products p ON p.product_id = si.product_id
 WHERE s.status = 'COMPLETED'
 GROUP BY p.product_id, p.sku, p.product_name
 ORDER BY revenue DESC;

-- Current stock position with valuation.
CREATE OR REPLACE VIEW vw_stock_position AS
SELECT p.product_id,
       p.sku,
       p.product_name,
       c.category_name,
       p.stock_qty,
       p.cost_price,
       p.sale_price,
       p.stock_qty * p.cost_price AS stock_value
  FROM products p
  JOIN categories c ON c.category_id = p.category_id
 WHERE p.is_active = 'Y';
