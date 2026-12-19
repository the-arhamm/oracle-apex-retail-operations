-- Retail Operations System
-- 02_packages.sql
-- All stock movement goes through this package.
-- Pages never update products.stock_qty directly.
-- Run after 01_tables.sql.

CREATE OR REPLACE PACKAGE pkg_retail AS

    -- Open a new sale at the POS and return its id.
    FUNCTION create_sale (
        p_cashier_id     IN sales.cashier_id%TYPE,
        p_customer_id    IN sales.customer_id%TYPE DEFAULT NULL,
        p_payment_method IN sales.payment_method%TYPE DEFAULT 'CASH'
    ) RETURN sales.sale_id%TYPE;

    -- Add one item to an open sale.
    -- Checks stock, deducts it and writes the ledger entry.
    PROCEDURE add_sale_item (
        p_sale_id    IN sale_items.sale_id%TYPE,
        p_product_id IN sale_items.product_id%TYPE,
        p_quantity   IN sale_items.quantity%TYPE
    );

    -- Finalise an open sale. A sale with no items cannot be completed.
    PROCEDURE complete_sale (
        p_sale_id IN sales.sale_id%TYPE
    );

    -- Cancel an open sale and put every item back into stock.
    PROCEDURE cancel_sale (
        p_sale_id IN sales.sale_id%TYPE
    );

    -- Receive stock from a supplier in one call.
    -- Creates the purchase, adds stock and writes the ledger entry.
    FUNCTION receive_purchase (
        p_supplier_id IN purchases.supplier_id%TYPE,
        p_product_id  IN purchase_items.product_id%TYPE,
        p_quantity    IN purchase_items.quantity%TYPE,
        p_unit_cost   IN purchase_items.unit_cost%TYPE,
        p_received_by IN purchases.received_by%TYPE
    ) RETURN purchases.purchase_id%TYPE;

    -- Return one item from a completed sale back into stock.
    -- A return can never exceed the quantity that was sold.
    FUNCTION process_return (
        p_sale_id      IN sale_returns.sale_id%TYPE,
        p_product_id   IN return_items.product_id%TYPE,
        p_quantity     IN return_items.quantity%TYPE,
        p_processed_by IN sale_returns.processed_by%TYPE,
        p_reason       IN sale_returns.reason%TYPE DEFAULT NULL
    ) RETURN sale_returns.return_id%TYPE;

END pkg_retail;
/

CREATE OR REPLACE PACKAGE BODY pkg_retail AS

    PROCEDURE write_ledger (
        p_product_id     IN stock_ledger.product_id%TYPE,
        p_movement_type  IN stock_ledger.movement_type%TYPE,
        p_qty_in         IN stock_ledger.qty_in%TYPE,
        p_qty_out        IN stock_ledger.qty_out%TYPE,
        p_balance_after  IN stock_ledger.balance_after%TYPE,
        p_reference_type IN stock_ledger.reference_type%TYPE,
        p_reference_id   IN stock_ledger.reference_id%TYPE,
        p_created_by     IN stock_ledger.created_by%TYPE
    ) IS
    BEGIN
        INSERT INTO stock_ledger (
            product_id, movement_type, qty_in, qty_out, balance_after,
            reference_type, reference_id, created_by
        ) VALUES (
            p_product_id, p_movement_type, p_qty_in, p_qty_out, p_balance_after,
            p_reference_type, p_reference_id, p_created_by
        );
    END write_ledger;

    PROCEDURE refresh_sale_total (
        p_sale_id IN sales.sale_id%TYPE
    ) IS
    BEGIN
        UPDATE sales s
           SET s.total_amount = (
                   SELECT NVL(SUM(si.line_total), 0)
                     FROM sale_items si
                    WHERE si.sale_id = s.sale_id
               ) - s.discount
         WHERE s.sale_id = p_sale_id;
    END refresh_sale_total;

    FUNCTION create_sale (
        p_cashier_id     IN sales.cashier_id%TYPE,
        p_customer_id    IN sales.customer_id%TYPE DEFAULT NULL,
        p_payment_method IN sales.payment_method%TYPE DEFAULT 'CASH'
    ) RETURN sales.sale_id%TYPE IS
        l_sale_id sales.sale_id%TYPE;
    BEGIN
        INSERT INTO sales (customer_id, cashier_id, payment_method)
        VALUES (p_customer_id, p_cashier_id, p_payment_method)
        RETURNING sale_id INTO l_sale_id;

        RETURN l_sale_id;
    END create_sale;

    PROCEDURE add_sale_item (
        p_sale_id    IN sale_items.sale_id%TYPE,
        p_product_id IN sale_items.product_id%TYPE,
        p_quantity   IN sale_items.quantity%TYPE
    ) IS
        l_status     sales.status%TYPE;
        l_cashier_id sales.cashier_id%TYPE;
        l_stock      products.stock_qty%TYPE;
        l_price      products.sale_price%TYPE;
        l_active     products.is_active%TYPE;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Quantity must be greater than zero.');
        END IF;

        SELECT status, cashier_id
          INTO l_status, l_cashier_id
          FROM sales
         WHERE sale_id = p_sale_id;

        IF l_status <> 'OPEN' THEN
            RAISE_APPLICATION_ERROR(-20002, 'Items can only be added to an open sale.');
        END IF;

        -- Lock the product row so two cashiers cannot sell the same last unit.
        SELECT stock_qty, sale_price, is_active
          INTO l_stock, l_price, l_active
          FROM products
         WHERE product_id = p_product_id
           FOR UPDATE;

        IF l_active <> 'Y' THEN
            RAISE_APPLICATION_ERROR(-20003, 'This product is not active.');
        END IF;

        IF l_stock < p_quantity THEN
            RAISE_APPLICATION_ERROR(-20004,
                'Not enough stock. Available quantity is ' || l_stock || '.');
        END IF;

        INSERT INTO sale_items (sale_id, product_id, quantity, unit_price)
        VALUES (p_sale_id, p_product_id, p_quantity, l_price);

        UPDATE products
           SET stock_qty = stock_qty - p_quantity
         WHERE product_id = p_product_id;

        write_ledger(
            p_product_id     => p_product_id,
            p_movement_type  => 'SALE',
            p_qty_in         => 0,
            p_qty_out        => p_quantity,
            p_balance_after  => l_stock - p_quantity,
            p_reference_type => 'SALE',
            p_reference_id   => p_sale_id,
            p_created_by     => l_cashier_id
        );

        refresh_sale_total(p_sale_id);
    END add_sale_item;

    PROCEDURE complete_sale (
        p_sale_id IN sales.sale_id%TYPE
    ) IS
        l_items NUMBER;
    BEGIN
        SELECT COUNT(*)
          INTO l_items
          FROM sale_items
         WHERE sale_id = p_sale_id;

        IF l_items = 0 THEN
            RAISE_APPLICATION_ERROR(-20005, 'An empty sale cannot be completed.');
        END IF;

        UPDATE sales
           SET status = 'COMPLETED'
         WHERE sale_id = p_sale_id
           AND status = 'OPEN';

        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20006, 'Only an open sale can be completed.');
        END IF;
    END complete_sale;

    PROCEDURE cancel_sale (
        p_sale_id IN sales.sale_id%TYPE
    ) IS
        l_status     sales.status%TYPE;
        l_cashier_id sales.cashier_id%TYPE;
        l_stock      products.stock_qty%TYPE;
    BEGIN
        SELECT status, cashier_id
          INTO l_status, l_cashier_id
          FROM sales
         WHERE sale_id = p_sale_id;

        IF l_status <> 'OPEN' THEN
            RAISE_APPLICATION_ERROR(-20007, 'Only an open sale can be cancelled.');
        END IF;

        FOR item IN (
            SELECT product_id, quantity
              FROM sale_items
             WHERE sale_id = p_sale_id
        ) LOOP
            SELECT stock_qty
              INTO l_stock
              FROM products
             WHERE product_id = item.product_id
               FOR UPDATE;

            UPDATE products
               SET stock_qty = stock_qty + item.quantity
             WHERE product_id = item.product_id;

            write_ledger(
                p_product_id     => item.product_id,
                p_movement_type  => 'ADJUSTMENT',
                p_qty_in         => item.quantity,
                p_qty_out        => 0,
                p_balance_after  => l_stock + item.quantity,
                p_reference_type => 'SALE_CANCEL',
                p_reference_id   => p_sale_id,
                p_created_by     => l_cashier_id
            );
        END LOOP;

        UPDATE sales
           SET status = 'CANCELLED'
         WHERE sale_id = p_sale_id;
    END cancel_sale;

    FUNCTION receive_purchase (
        p_supplier_id IN purchases.supplier_id%TYPE,
        p_product_id  IN purchase_items.product_id%TYPE,
        p_quantity    IN purchase_items.quantity%TYPE,
        p_unit_cost   IN purchase_items.unit_cost%TYPE,
        p_received_by IN purchases.received_by%TYPE
    ) RETURN purchases.purchase_id%TYPE IS
        l_purchase_id purchases.purchase_id%TYPE;
        l_stock       products.stock_qty%TYPE;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20008, 'Quantity must be greater than zero.');
        END IF;

        INSERT INTO purchases (supplier_id, received_by, total_amount)
        VALUES (p_supplier_id, p_received_by, p_quantity * p_unit_cost)
        RETURNING purchase_id INTO l_purchase_id;

        INSERT INTO purchase_items (purchase_id, product_id, quantity, unit_cost)
        VALUES (l_purchase_id, p_product_id, p_quantity, p_unit_cost);

        SELECT stock_qty
          INTO l_stock
          FROM products
         WHERE product_id = p_product_id
           FOR UPDATE;

        UPDATE products
           SET stock_qty  = stock_qty + p_quantity,
               cost_price = p_unit_cost
         WHERE product_id = p_product_id;

        write_ledger(
            p_product_id     => p_product_id,
            p_movement_type  => 'PURCHASE',
            p_qty_in         => p_quantity,
            p_qty_out        => 0,
            p_balance_after  => l_stock + p_quantity,
            p_reference_type => 'PURCHASE',
            p_reference_id   => l_purchase_id,
            p_created_by     => p_received_by
        );

        RETURN l_purchase_id;
    END receive_purchase;

    FUNCTION process_return (
        p_sale_id      IN sale_returns.sale_id%TYPE,
        p_product_id   IN return_items.product_id%TYPE,
        p_quantity     IN return_items.quantity%TYPE,
        p_processed_by IN sale_returns.processed_by%TYPE,
        p_reason       IN sale_returns.reason%TYPE DEFAULT NULL
    ) RETURN sale_returns.return_id%TYPE IS
        l_status       sales.status%TYPE;
        l_sold_qty     NUMBER;
        l_returned_qty NUMBER;
        l_unit_price   sale_items.unit_price%TYPE;
        l_stock        products.stock_qty%TYPE;
        l_return_id    sale_returns.return_id%TYPE;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20009, 'Quantity must be greater than zero.');
        END IF;

        SELECT status
          INTO l_status
          FROM sales
         WHERE sale_id = p_sale_id;

        IF l_status <> 'COMPLETED' THEN
            RAISE_APPLICATION_ERROR(-20010, 'Returns are only allowed on completed sales.');
        END IF;

        SELECT NVL(SUM(quantity), 0), MAX(unit_price)
          INTO l_sold_qty, l_unit_price
          FROM sale_items
         WHERE sale_id = p_sale_id
           AND product_id = p_product_id;

        IF l_sold_qty = 0 THEN
            RAISE_APPLICATION_ERROR(-20011, 'This product was not part of the sale.');
        END IF;

        SELECT NVL(SUM(ri.quantity), 0)
          INTO l_returned_qty
          FROM return_items ri
          JOIN sale_returns sr ON sr.return_id = ri.return_id
         WHERE sr.sale_id = p_sale_id
           AND ri.product_id = p_product_id;

        IF l_returned_qty + p_quantity > l_sold_qty THEN
            RAISE_APPLICATION_ERROR(-20012,
                'Return quantity is more than the quantity sold.');
        END IF;

        INSERT INTO sale_returns (sale_id, processed_by, reason, total_amount)
        VALUES (p_sale_id, p_processed_by, p_reason, p_quantity * l_unit_price)
        RETURNING return_id INTO l_return_id;

        INSERT INTO return_items (return_id, product_id, quantity, unit_price)
        VALUES (l_return_id, p_product_id, p_quantity, l_unit_price);

        SELECT stock_qty
          INTO l_stock
          FROM products
         WHERE product_id = p_product_id
           FOR UPDATE;

        UPDATE products
           SET stock_qty = stock_qty + p_quantity
         WHERE product_id = p_product_id;

        write_ledger(
            p_product_id     => p_product_id,
            p_movement_type  => 'RETURN',
            p_qty_in         => p_quantity,
            p_qty_out        => 0,
            p_balance_after  => l_stock + p_quantity,
            p_reference_type => 'RETURN',
            p_reference_id   => l_return_id,
            p_created_by     => p_processed_by
        );

        RETURN l_return_id;
    END process_return;

END pkg_retail;
/
