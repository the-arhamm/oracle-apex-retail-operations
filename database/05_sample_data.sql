-- Retail Operations System
-- 05_sample_data.sql
-- Fictional sample data only. No real business data.
-- Run after 01_tables.sql. Safe to skip in a real deployment.

INSERT INTO app_users (user_id, username, full_name, role_name)
VALUES (1, 'admin', 'System Admin', 'ADMIN');
INSERT INTO app_users (user_id, username, full_name, role_name)
VALUES (2, 'manager', 'Store Manager', 'MANAGER');
INSERT INTO app_users (user_id, username, full_name, role_name)
VALUES (3, 'cashier', 'Counter Cashier', 'CASHIER');

INSERT INTO categories (category_id, category_name) VALUES (1, 'Grocery');
INSERT INTO categories (category_id, category_name) VALUES (2, 'Beverages');
INSERT INTO categories (category_id, category_name) VALUES (3, 'Household');

INSERT INTO suppliers (supplier_id, supplier_name, contact_name, phone)
VALUES (1, 'Demo Foods Ltd', 'Demo Contact', '0300-0000001');
INSERT INTO suppliers (supplier_id, supplier_name, contact_name, phone)
VALUES (2, 'Sample Beverages Co', 'Sample Contact', '0300-0000002');

INSERT INTO products (product_id, sku, product_name, category_id, supplier_id,
                      cost_price, sale_price, stock_qty, reorder_level)
VALUES (1, 'GRC-001', 'Basmati Rice 5kg', 1, 1, 1450, 1650, 40, 10);
INSERT INTO products (product_id, sku, product_name, category_id, supplier_id,
                      cost_price, sale_price, stock_qty, reorder_level)
VALUES (2, 'GRC-002', 'Cooking Oil 1L', 1, 1, 520, 590, 60, 15);
INSERT INTO products (product_id, sku, product_name, category_id, supplier_id,
                      cost_price, sale_price, stock_qty, reorder_level)
VALUES (3, 'BEV-001', 'Orange Juice 1L', 2, 2, 210, 260, 8, 12);
INSERT INTO products (product_id, sku, product_name, category_id, supplier_id,
                      cost_price, sale_price, stock_qty, reorder_level)
VALUES (4, 'HLD-001', 'Dish Wash Liquid 500ml', 3, 1, 180, 230, 35, 10);

-- Opening stock entries so the ledger explains the starting balance.
INSERT INTO stock_ledger (product_id, movement_type, qty_in, balance_after, created_by)
VALUES (1, 'OPENING', 40, 40, 1);
INSERT INTO stock_ledger (product_id, movement_type, qty_in, balance_after, created_by)
VALUES (2, 'OPENING', 60, 60, 1);
INSERT INTO stock_ledger (product_id, movement_type, qty_in, balance_after, created_by)
VALUES (3, 'OPENING', 8, 8, 1);
INSERT INTO stock_ledger (product_id, movement_type, qty_in, balance_after, created_by)
VALUES (4, 'OPENING', 35, 35, 1);

INSERT INTO customers (customer_id, customer_name, phone)
VALUES (1, 'Walk In Customer', NULL);
INSERT INTO customers (customer_id, customer_name, phone)
VALUES (2, 'Demo Customer', '0300-0000003');

COMMIT;
