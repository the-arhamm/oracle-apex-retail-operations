# APEX Application Blueprint

Page by page build notes for the Retail Operations System.
Authentication uses APEX Accounts or a custom scheme against `app_users`.
After login, the user role is stored in session state as `APP_ROLE`.

## Roles

| Role | Access |
| --- | --- |
| ADMIN | Everything, including user management and audit log |
| MANAGER | Products, suppliers, purchases, all reports, dashboard |
| CASHIER | POS, returns, daily sales of own counter |

Authorization schemes: `IS_ADMIN`, `IS_MANAGER_OR_ADMIN`, `IS_CASHIER_OR_ABOVE`.
Each scheme is a PL/SQL function body check on `:APP_ROLE`.

## Pages

### 1. Dashboard
- KPI cards from `vw_dashboard_kpis`. Today sales, month sales, today orders, low stock count.
- Bar chart of monthly revenue from `vw_monthly_revenue`.
- Interactive report of `vw_low_stock` so reordering is one click away.
- Top products report from `vw_top_products`.

### 2. Sales POS
- Customer select list, payment method radio group.
- Product search by name or SKU. Dynamic action adds the product to the cart collection.
- Cart shown as an interactive grid over an APEX collection.
- Quantity change recalculates line total with a dynamic action.
- Checkout button runs a PL/SQL process. It calls `pkg_retail.create_sale`, then `pkg_retail.add_sale_item` for each cart row, then `pkg_retail.complete_sale`. One transaction, so a stock failure rolls the whole sale back.
- Validation: cart cannot be empty. Quantity must be greater than zero.

### 3. Products
- Interactive report on `products` joined to category and supplier.
- Admin only interactive grid for create, update and delete.
- Stock quantity is read only on the page. Stock changes only through purchases, sales and returns.
- Row action opens purchase history for the product.

### 4. Suppliers
- Interactive report and form on `suppliers`.
- Row action opens purchase history for the supplier.

### 5. Receive Purchase
- Supplier, product, quantity and unit cost items.
- Process calls `pkg_retail.receive_purchase`.
- Validation: quantity and unit cost greater than zero.

### 6. Returns
- Enter sale id. Page shows the sale items.
- Select product and return quantity, enter reason.
- Process calls `pkg_retail.process_return`.
- Validation: return quantity cannot exceed sold quantity. The package enforces this too, so the rule holds even outside the page.

### 7. Daily Sales Report
- Date range items with a search button.
- Interactive report on `vw_daily_sales`. Gross, returns, net and order count.
- Download as CSV enabled.

### 8. Monthly Revenue Report
- Month range items.
- Chart plus interactive report on `vw_monthly_revenue`.

### 9. Stock Ledger
- Product select list.
- Interactive report on `stock_ledger` for that product, oldest first, with running balance.

### 10. Returns Summary
- Date range items.
- Interactive report grouped by product. Return count, quantity and amount.

### 11. Audit Log
- Admin only.
- Filters for table name and date range.
- Interactive report on `audit_log`, newest first.

### 12. Users
- Admin only.
- Interactive grid on `app_users` with role select list and active flag.

## Build notes

- Every write process calls the package. Pages never update stock or totals directly.
- Error messages from the package use `RAISE_APPLICATION_ERROR` with clear text, so APEX shows them to the user as they are.
- Report queries live in `reports/report_queries.sql` with the page item names used above.
