-- Retail Operations System
-- 06_indexes.sql
-- Indexes for the queries the APEX pages and reports run most.
-- Run after 01_tables.sql. Safe to run once on a fresh schema.

-- Sales list page filters by date and status, newest first.
CREATE INDEX idx_sales_date_status
    ON sales (sale_date DESC, status);

-- Customer history and top customer report.
CREATE INDEX idx_sales_customer_date
    ON sales (customer_id, sale_date DESC);

-- Returns summary joins returns to the original sale.
CREATE INDEX idx_sale_returns_sale
    ON sale_returns (sale_id, return_date);

-- Purchase receiving screen lists open orders by supplier.
CREATE INDEX idx_purchases_supplier_status
    ON purchases (supplier_id, status, purchase_date DESC);

-- Low stock dashboard scans active products below reorder level.
-- A function based index keeps only the rows the dashboard needs.
CREATE INDEX idx_products_low_stock
    ON products (CASE WHEN is_active = 'Y'
                       AND stock_qty <= reorder_level
                      THEN stock_qty END);

-- Product search page searches by name inside a category.
CREATE INDEX idx_products_category_name
    ON products (category_id, UPPER(product_name));

-- Audit log page filters by table and user, newest first.
CREATE INDEX idx_audit_log_table_user_date
    ON audit_log (table_name, changed_by, changed_at DESC);

-- Keep statistics fresh after bulk loads so the optimizer
-- picks these indexes instead of full table scans.
BEGIN
    DBMS_STATS.GATHER_SCHEMA_STATS(
        ownname          => USER,
        cascade          => TRUE,
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE
    );
END;
/
