<div align="center">

# Retail Operations System

![Oracle APEX](https://img.shields.io/badge/Oracle%20APEX-C74634?style=for-the-badge&logo=oracle&logoColor=white)
![Oracle Database](https://img.shields.io/badge/Oracle%20Database-F80000?style=for-the-badge&logo=oracle&logoColor=white)
![PL/SQL](https://img.shields.io/badge/PL%2FSQL-0F4C75?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-2E7D32?style=for-the-badge)

</div>

An inventory, point of sale and reporting system built with Oracle APEX, Oracle Database and PL/SQL.

This repository holds the database layer of the system and the APEX page blueprint. The schema is a clean demonstration version of the retail system I built. All sample data is fictional. No company data is included.

## Modules

1. Role based login. Admin, Manager and Cashier roles.
2. Sales POS. Cart, payment and sale finalisation with automatic stock deduction.
3. Product management with purchase history.
4. Supplier management with purchase history.
5. Executive dashboard with KPIs and sales trend.
6. Daily sales report. Gross sales, returns and net sales.
7. Monthly revenue report.
8. Stock ledger report. Every purchase, sale and return traced per product.
9. Returns summary.
10. Audit log. Insert, update and delete tracked with user and timestamp.
11. Supplier purchase summary. Spend by supplier and orders awaiting receipt (`reports/supplier_purchase_summary.sql`).
12. Payment method summary. Cash, card and bank totals by method and cashier (`reports/payment_method_summary.sql`).
13. Stock movement summary. Quantity in, quantity out and net movement by movement type and category (`reports/stock_movement_summary.sql`).
14. Top selling products this month. Top 10 by revenue in the current calendar month, with quantity sold and revenue share (`reports/top_selling_products_this_month.sql`).
15. Sales by category this month. Orders, quantity, revenue and revenue share per category (`reports/sales_by_category_this_month.sql`).

## How stock stays correct

Stock is never edited directly from a page. Every movement goes through the `pkg_retail` package.

- A sale item locks the product row, checks available stock, deducts the quantity and writes a stock ledger entry in the same transaction.
- A purchase adds stock and writes a ledger entry.
- A return puts stock back and writes a ledger entry.
- If any step fails, the whole transaction rolls back. Stock and ledger can never disagree.

## Repository layout

| Path | What is in it |
| --- | --- |
| `database/01_tables.sql` | Tables, keys, constraints and indexes |
| `database/02_packages.sql` | `pkg_retail` business logic |
| `database/03_triggers.sql` | Audit log triggers |
| `database/04_views.sql` | Dashboard and report views |
| `database/06_indexes.sql` | Performance indexes for pages and reports |
| `database/05_sample_data.sql` | Fictional sample data |
| `reports/report_queries.sql` | Daily, monthly, stock ledger and returns queries |
| `reports/customer_and_reorder_reports.sql` | Top customers, reorder suggestions, slow moving stock and category margin |
| `reports/stock_movement_summary.sql` | Stock quantity in, out and net movement by type and category |
| `reports/top_selling_products_this_month.sql` | Top 10 products by revenue in the current calendar month |
| `reports/sales_by_category_this_month.sql` | Sales by category in the current calendar month |
| `reports/reorder_value.sql` | Low stock products with quantity to order and estimated cost |
| `apex/APP_BLUEPRINT.md` | APEX pages, processes, validations and roles |

## Data model

```mermaid
erDiagram
    APP_USERS ||--o{ SALES : "cashier"
    CUSTOMERS ||--o{ SALES : "buys"
    SALES ||--|{ SALE_ITEMS : "contains"
    PRODUCTS ||--o{ SALE_ITEMS : "sold in"
    SUPPLIERS ||--o{ PURCHASES : "supplies"
    PURCHASES ||--|{ PURCHASE_ITEMS : "contains"
    PRODUCTS ||--o{ PURCHASE_ITEMS : "bought in"
    CATEGORIES ||--o{ PRODUCTS : "groups"
    SUPPLIERS ||--o{ PRODUCTS : "default supplier"
    SALES ||--o{ SALE_RETURNS : "returned from"
    SALE_RETURNS ||--|{ RETURN_ITEMS : "contains"
    PRODUCTS ||--o{ STOCK_LEDGER : "movement"
```

## Install

Run the scripts in order in your Oracle schema, for example in APEX SQL Workshop or SQLcl.

```sql
@database/01_tables.sql
@database/02_packages.sql
@database/03_triggers.sql
@database/04_views.sql
@database/05_sample_data.sql
```

Then build the APEX application from `apex/APP_BLUEPRINT.md`. The blueprint lists every page, its source query, processes and validations, so the app can be recreated page by page.

## A quick test

```sql
DECLARE
    l_sale_id sales.sale_id%TYPE;
BEGIN
    l_sale_id := pkg_retail.create_sale(p_cashier_id => 3, p_customer_id => 1, p_payment_method => 'CASH');
    pkg_retail.add_sale_item(p_sale_id => l_sale_id, p_product_id => 1, p_quantity => 2);
    pkg_retail.complete_sale(p_sale_id => l_sale_id);
    COMMIT;
END;
/
```

After this block, product stock is reduced by 2, a `SALE` row exists in `stock_ledger`, and the sale total is set.

## Built by

Arham Naeem, Software Engineer, Faisalabad, Pakistan.
Oracle APEX and PL/SQL developer working on database driven ERP systems.
LinkedIn: https://www.linkedin.com/in/arhammdev
