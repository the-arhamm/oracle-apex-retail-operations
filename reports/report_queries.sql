-- Retail Operations System
-- report_queries.sql
-- Queries behind the report pages.
-- Bind variables use APEX page item names, for example :P10_FROM_DATE.

-- Daily sales report. Gross, returns and net per day.
SELECT sale_day,
       gross_sales,
       returns_amount,
       net_sales,
       order_count
  FROM vw_daily_sales
 WHERE sale_day BETWEEN :P10_FROM_DATE AND :P10_TO_DATE
 ORDER BY sale_day;

-- Monthly revenue report.
SELECT TO_CHAR(sale_month, 'Mon YYYY') AS month_name,
       order_count,
       revenue
  FROM vw_monthly_revenue
 WHERE sale_month BETWEEN TRUNC(:P11_FROM_DATE, 'MM')
                      AND TRUNC(:P11_TO_DATE, 'MM')
 ORDER BY sale_month;

-- Stock ledger for one product. Full movement history with balance.
SELECT l.created_at,
       l.movement_type,
       l.qty_in,
       l.qty_out,
       l.balance_after,
       l.reference_type,
       l.reference_id,
       u.full_name AS created_by
  FROM stock_ledger l
  LEFT JOIN app_users u ON u.user_id = l.created_by
 WHERE l.product_id = :P12_PRODUCT_ID
 ORDER BY l.created_at, l.ledger_id;

-- Returns summary by product.
SELECT p.sku,
       p.product_name,
       COUNT(DISTINCT sr.return_id) AS return_count,
       SUM(ri.quantity)             AS qty_returned,
       SUM(ri.line_total)           AS amount_returned
  FROM return_items ri
  JOIN sale_returns sr ON sr.return_id = ri.return_id
  JOIN products p      ON p.product_id = ri.product_id
 WHERE sr.return_date BETWEEN :P13_FROM_DATE AND :P13_TO_DATE
 GROUP BY p.sku, p.product_name
 ORDER BY amount_returned DESC;

-- Purchase history for one product.
SELECT pu.purchase_date,
       s.supplier_name,
       pi.quantity,
       pi.unit_cost,
       pi.line_total
  FROM purchase_items pi
  JOIN purchases pu ON pu.purchase_id = pi.purchase_id
  JOIN suppliers s  ON s.supplier_id = pu.supplier_id
 WHERE pi.product_id = :P14_PRODUCT_ID
 ORDER BY pu.purchase_date DESC;

-- Sales by cashier for a date range.
SELECT u.full_name AS cashier,
       COUNT(*)            AS order_count,
       SUM(s.total_amount) AS total_sales
  FROM sales s
  JOIN app_users u ON u.user_id = s.cashier_id
 WHERE s.status = 'COMPLETED'
   AND s.sale_date BETWEEN :P15_FROM_DATE AND :P15_TO_DATE
 GROUP BY u.full_name
 ORDER BY total_sales DESC;

-- Audit log search.
SELECT changed_at,
       table_name,
       record_id,
       action_name,
       old_value,
       new_value,
       changed_by
  FROM audit_log
 WHERE table_name = NVL(:P16_TABLE_NAME, table_name)
   AND changed_at BETWEEN :P16_FROM_DATE AND :P16_TO_DATE
 ORDER BY changed_at DESC;
