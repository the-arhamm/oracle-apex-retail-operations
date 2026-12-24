-- Retail Operations System
-- supplier_purchase_summary.sql
-- Supplier purchasing summary and orders still awaiting receipt.
-- Bind variables use APEX page item names.

-- Purchase summary by supplier for a date range.
-- Only received purchases count towards spend. The share column
-- shows each supplier as a percentage of total received spend.
SELECT s.supplier_id,
       s.supplier_name,
       COUNT(pu.purchase_id)          AS purchase_count,
       SUM(pu.total_amount)           AS total_spend,
       ROUND(AVG(pu.total_amount), 2) AS avg_purchase_value,
       MAX(pu.purchase_date)          AS last_purchase_date,
       ROUND(SUM(pu.total_amount) * 100
             / NULLIF(SUM(SUM(pu.total_amount)) OVER (), 0), 2)
                                      AS spend_share_pct
  FROM purchases pu
  JOIN suppliers s ON s.supplier_id = pu.supplier_id
 WHERE pu.status = 'RECEIVED'
   AND pu.purchase_date BETWEEN :P22_FROM_DATE AND :P22_TO_DATE
 GROUP BY s.supplier_id, s.supplier_name
 ORDER BY total_spend DESC;

-- Orders placed but not yet received, oldest first.
-- Helps follow up delayed deliveries before stock runs low.
SELECT pu.purchase_id,
       pu.purchase_date,
       TRUNC(SYSDATE) - TRUNC(pu.purchase_date) AS days_waiting,
       s.supplier_name,
       s.contact_name,
       s.phone,
       pu.total_amount,
       u.full_name AS ordered_by
  FROM purchases pu
  JOIN suppliers s ON s.supplier_id = pu.supplier_id
  JOIN app_users u ON u.user_id = pu.received_by
 WHERE pu.status = 'ORDERED'
 ORDER BY pu.purchase_date;
