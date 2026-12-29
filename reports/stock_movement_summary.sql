-- Retail Operations System
-- stock_movement_summary.sql
-- Stock movements by type for a date range.
-- Demonstration schema with fictional sample data. No company data.
-- Bind variables use APEX page item names.

-- Movement summary by type. Every movement type appears, even
-- with no movements in the range, so the report stays complete.
-- Net movement is quantity in minus quantity out.
WITH movement_types AS (
    SELECT 'OPENING' AS movement_type FROM dual
    UNION ALL
    SELECT 'PURCHASE' FROM dual
    UNION ALL
    SELECT 'SALE' FROM dual
    UNION ALL
    SELECT 'RETURN' FROM dual
    UNION ALL
    SELECT 'ADJUSTMENT' FROM dual
)
SELECT m.movement_type,
       COUNT(l.ledger_id)                  AS movement_count,
       COUNT(DISTINCT l.product_id)        AS products_affected,
       NVL(SUM(l.qty_in), 0)               AS total_qty_in,
       NVL(SUM(l.qty_out), 0)              AS total_qty_out,
       NVL(SUM(l.qty_in), 0)
           - NVL(SUM(l.qty_out), 0)        AS net_movement
  FROM movement_types m
  LEFT JOIN stock_ledger l
         ON l.movement_type = m.movement_type
        AND l.created_at BETWEEN :P24_FROM_DATE AND :P24_TO_DATE
 GROUP BY m.movement_type
 ORDER BY movement_count DESC, m.movement_type;

-- Net stock movement by category for the same date range.
-- Shows which categories gained or lost the most stock overall.
SELECT c.category_name,
       COUNT(l.ledger_id)                  AS movement_count,
       COUNT(DISTINCT l.product_id)        AS products_affected,
       SUM(l.qty_in)                       AS total_qty_in,
       SUM(l.qty_out)                      AS total_qty_out,
       SUM(l.qty_in) - SUM(l.qty_out)      AS net_movement
  FROM stock_ledger l
  JOIN products p   ON p.product_id = l.product_id
  JOIN categories c ON c.category_id = p.category_id
 WHERE l.created_at BETWEEN :P24_FROM_DATE AND :P24_TO_DATE
 GROUP BY c.category_name
 ORDER BY net_movement DESC;
