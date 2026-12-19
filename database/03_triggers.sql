-- Retail Operations System
-- 03_triggers.sql
-- Audit log triggers for products, sales and returns.
-- Run after 01_tables.sql.

CREATE OR REPLACE TRIGGER trg_products_audit
AFTER INSERT OR UPDATE OR DELETE ON products
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, new_value, changed_by)
        VALUES ('PRODUCTS', :NEW.product_id, 'INSERT',
                :NEW.sku || ' | ' || :NEW.product_name ||
                ' | price ' || :NEW.sale_price,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF UPDATING THEN
        INSERT INTO audit_log (table_name, record_id, action_name,
                               old_value, new_value, changed_by)
        VALUES ('PRODUCTS', :NEW.product_id, 'UPDATE',
                :OLD.sku || ' | price ' || :OLD.sale_price ||
                ' | stock ' || :OLD.stock_qty,
                :NEW.sku || ' | price ' || :NEW.sale_price ||
                ' | stock ' || :NEW.stock_qty,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF DELETING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, old_value, changed_by)
        VALUES ('PRODUCTS', :OLD.product_id, 'DELETE',
                :OLD.sku || ' | ' || :OLD.product_name,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_sales_audit
AFTER INSERT OR UPDATE OR DELETE ON sales
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, new_value, changed_by)
        VALUES ('SALES', :NEW.sale_id, 'INSERT',
                'status ' || :NEW.status || ' | total ' || :NEW.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF UPDATING THEN
        INSERT INTO audit_log (table_name, record_id, action_name,
                               old_value, new_value, changed_by)
        VALUES ('SALES', :NEW.sale_id, 'UPDATE',
                'status ' || :OLD.status || ' | total ' || :OLD.total_amount,
                'status ' || :NEW.status || ' | total ' || :NEW.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF DELETING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, old_value, changed_by)
        VALUES ('SALES', :OLD.sale_id, 'DELETE',
                'status ' || :OLD.status || ' | total ' || :OLD.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_returns_audit
AFTER INSERT OR UPDATE OR DELETE ON sale_returns
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, new_value, changed_by)
        VALUES ('SALE_RETURNS', :NEW.return_id, 'INSERT',
                'sale ' || :NEW.sale_id || ' | total ' || :NEW.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF UPDATING THEN
        INSERT INTO audit_log (table_name, record_id, action_name,
                               old_value, new_value, changed_by)
        VALUES ('SALE_RETURNS', :NEW.return_id, 'UPDATE',
                'total ' || :OLD.total_amount,
                'total ' || :NEW.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    ELSIF DELETING THEN
        INSERT INTO audit_log (table_name, record_id, action_name, old_value, changed_by)
        VALUES ('SALE_RETURNS', :OLD.return_id, 'DELETE',
                'sale ' || :OLD.sale_id || ' | total ' || :OLD.total_amount,
                SYS_CONTEXT('USERENV', 'SESSION_USER'));
    END IF;
END;
/
