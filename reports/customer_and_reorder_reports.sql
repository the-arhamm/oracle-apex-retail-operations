-- Retail Operations System
-- customer_and_reorder_reports.sql
-- Customer sales and reorder planning queries.
-- Bind variables use APEX page item names.

-- Top customers by net sales in a date range.
-- Returns are subtracted so the ranking shows real value.
SELECT c.customer_id,
       c.customer_name,
       COUNT(DISTINCT s.sale_id) AS order_count,
       SUM(s.total_amount)       AS gross_sales,
       NVL(r.returns_amount, 0)  AS returns_amount,
       SUM(s.total_amount) - NVL(r.returns_amount, 0) AS net_sales,
       MAX(s.sale_date)          AS last_order_date
  FROM sales s
  JOIN customers c ON c.customer_id = s.customer_id
  LEFT JOIN (
        SELECT sr.sale_id, SUM(sr.total_amount) AS returns_amount
          FROM sale_returns sr
         GROUP BY sr.sale_id
       ) r ON r.sale_id = s.sale_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date BETWEEN :P20_FROM_DATE AND :P20_TO_DATE
 GROUP BY c.customer_id, c.customer_name, r.returns_amount
 ORDER BY net_sales DESC;

-- Reorder suggestion list.
-- Suggests enough stock to reach twice the reorder level.
SELECT p.sku,
       p.product_name,
       c.category_name,
       s.supplier_name,
       p.stock_qty,
       p.reorder_level,
       (p.reorder_level * 2) - p.stock_qty AS suggested_order_qty,
       ((p.reorder_level * 2) - p.stock_qty) * p.cost_price AS estimated_cost
  FROM products p
  JOIN categories c ON c.category_id = p.category_id
  LEFT JOIN suppliers s ON s.supplier_id = p.supplier_id
 WHERE p.is_active = 'Y'
   AND p.stock_qty <= p.reorder_level
 ORDER BY estimated_cost DESC;

-- Slow moving products. No sale in the last 90 days.
SELECT p.sku,
       p.product_name,
       p.stock_qty,
       p.stock_qty * p.cost_price AS stock_value,
       MAX(s.sale_date)           AS last_sale_date
  FROM products p
  LEFT JOIN sale_items si ON si.product_id = p.product_id
  LEFT JOIN sales s
         ON s.sale_id = si.sale_id
        AND s.status = 'COMPLETED'
 WHERE p.is_active = 'Y'
   AND p.stock_qty > 0
 GROUP BY p.sku, p.product_name, p.stock_qty, p.cost_price
HAVING MAX(s.sale_date) IS NULL
    OR MAX(s.sale_date) < SYSDATE - 90
 ORDER BY stock_value DESC;

-- Gross margin by category for a date range.
SELECT c.category_name,
       SUM(si.quantity)                         AS qty_sold,
       SUM(si.line_total)                       AS revenue,
       SUM(si.quantity * p.cost_price)          AS cost,
       SUM(si.line_total) - SUM(si.quantity * p.cost_price) AS gross_margin
  FROM sale_items si
  JOIN sales s    ON s.sale_id = si.sale_id
  JOIN products p ON p.product_id = si.product_id
  JOIN categories c ON c.category_id = p.category_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date BETWEEN :P21_FROM_DATE AND :P21_TO_DATE
 GROUP BY c.category_name
 ORDER BY gross_margin DESC;
