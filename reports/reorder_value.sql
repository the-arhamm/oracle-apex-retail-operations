-- Retail Operations System
-- reorder_value.sql
-- Products at or below reorder level, with the cost to bring
-- stock back up to twice the reorder level.

SELECT p.sku,
       p.product_name,
       c.category_name,
       p.stock_qty,
       p.reorder_level,
       (p.reorder_level * 2 - p.stock_qty) AS qty_to_order,
       p.cost_price,
       ROUND((p.reorder_level * 2 - p.stock_qty) * p.cost_price, 2)
           AS estimated_order_cost
  FROM products p
  JOIN categories c ON c.category_id = p.category_id
 WHERE p.is_active = 'Y'
   AND p.stock_qty <= p.reorder_level
 ORDER BY estimated_order_cost DESC;
