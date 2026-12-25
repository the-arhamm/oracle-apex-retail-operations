-- Retail Operations System
-- inventory_value_by_category.sql
-- Stock value by category, at cost and at sale price.
-- Only active products are counted.

SELECT c.category_id,
       c.category_name,
       COUNT(p.product_id)                 AS product_count,
       SUM(p.stock_qty)                    AS units_in_stock,
       SUM(p.stock_qty * p.cost_price)     AS stock_value_at_cost,
       SUM(p.stock_qty * p.sale_price)     AS stock_value_at_sale_price,
       SUM(p.stock_qty * (p.sale_price - p.cost_price))
                                           AS potential_margin,
       SUM(CASE WHEN p.stock_qty <= p.reorder_level
                THEN 1 ELSE 0 END)         AS products_at_reorder_level
  FROM categories c
  JOIN products p ON p.category_id = c.category_id
 WHERE p.is_active = 'Y'
 GROUP BY c.category_id, c.category_name
 ORDER BY stock_value_at_cost DESC;
