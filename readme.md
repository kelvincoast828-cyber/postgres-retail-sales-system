# PostgreSQL Retail Sales & Order Management System (Shoe Retail)

## 1. Project Overview

This project models a simplified retail sales backend system for a shoe retail business using PostgreSQL. It focuses on relational data modeling, business logic enforcement at the database layer, and analytical reporting capabilities.

The system manages:

- Customers
- Products and Product Types
- Sales Orders and Sales Items
- Salespersons
- Countries

Beyond basic CRUD operations, the database embeds business rules directly in PostgreSQL using triggers, functions, indexes, views, and materialized views. The goal is to demonstrate practical backend data modeling and database-centric architecture suitable for real-world transactional systems.

---

## 2. System Architecture Overview

The system follows a layered database-centric architecture:

- **Core OLTP Layer**  
  Normalized relational schema handling transactional operations (orders, customers, products).

- **Business Logic Layer (Database-Level)**  
  - Triggers for enforcing invariants and automating calculations.
  - Stored functions encapsulating reusable business rules.

- **Analytics Layer**  
  - Materialized views for pre-aggregated reporting (e.g., monthly performance).
  - Optimized queries for revenue and performance analysis.

This separation ensures:

- Strong data integrity
- Reduced application-side complexity
- Efficient read-heavy reporting

---

## 3. Entity Relationship Summary

### Core Tables

- **country**
  - Referenced by customers.
  
- **customer**
  - Belongs to a country.
  - Can have multiple sales orders.

- **sales_person**
  - Associated with many sales orders.
  
- **product_type**
  - Categorizes products.

- **product**
  - Belongs to a product type.
  - Referenced in sales items.

- **sales_order**
  - Belongs to one customer.
  - Assigned to one salesperson.
  - Contains multiple sales items.
  - Stores `total_amount` (auto-calculated).

- **sales_item**
  - Belongs to one sales order.
  - References one product.
  - Stores quantity, discount, tax rate.

### Relationship Summary

- `customer (1) → (N) sales_order`
- `sales_person (1) → (N) sales_order`
- `sales_order (1) → (N) sales_item`
- `product (1) → (N) sales_item`
- `product_type (1) → (N) product`
- `country (1) → (N) customer`

All relationships are enforced using primary keys and foreign keys with referential integrity constraints.

---

## 4. Schema Design Decisions

- **3NF-Oriented Normalization**  
  Data is normalized to reduce redundancy:
  - Product types separated from products.
  - Sales order separated from sales items.
  - Country separated from customer.

- **Surrogate Primary Keys**  
  Integer-based primary keys are used for performance and indexing efficiency.

- **Foreign Key Constraints**  
  Enforced at the database level to guarantee referential integrity.

- **Monetary Fields**  
  Numeric/decimal types used for pricing, totals, discounts, and tax rates to prevent floating-point inaccuracies.

- **Separation of Transaction vs. Aggregation**  
  Order totals are stored but auto-maintained via triggers to balance performance and consistency.

---

## 5. Business Logic Implementation

Business rules are enforced inside PostgreSQL rather than relying solely on application code.

### Triggers

#### 1. Order Total Auto-Calculation Trigger

Whenever a `sales_item` is:

- Inserted
- Updated
- Deleted

The system automatically recalculates the corresponding `sales_order.total_amount`.

This ensures:

- No manual recalculation required
- Guaranteed consistency between line items and order totals
- Protection against partial updates

#### 2. Validation Trigger

Validation rules enforced at the database level:

- `quantity > 0`
- `discount >= 0`
- `tax_rate >= 0`
- Logical constraints on pricing inputs

This prevents invalid transactional data from ever being committed.

---

### Business Logic Functions

Encapsulated reusable logic includes:

- `calculate_order_total(order_id)`
- `check_month_orders(month, year)`
- `customer_by_state(state)`
- `customer_birthday(month)`
- `price_product_name(product_name)`
- `supplier_value()`
- `top_10_expensive_product()`
- `random_sales_person()`
- `get_salesperson_performance(salesperson_id)`
- `get_top_products_by_revenue(limit)`

These functions:

- Promote reusability
- Centralize domain logic
- Enable analytical queries without external tooling

---

## 6. Materialized Views & Analytics Layer

### Monthly Sales Performance

A materialized view aggregates:

- Total revenue per month
- Order volume
- Performance trends

Benefits:

- Precomputed aggregations
- Faster reporting queries
- Reduced computational overhead for repeated analysis

The view can be refreshed periodically:

```sql
REFRESH MATERIALIZED VIEW monthly_sales_performance;

7. Performance Considerations
Indexing Strategy

Indexes are created on:
- Foreign keys (customer_id, product_id, salesperson_id)
- Frequently filtered columns
- Join-heavy attributes

This improves:
- Join performance
- Lookup speed
- Analytical query execution
- Materialized Views

Used to:
- Reduce repeated aggregation costs
- Optimize reporting workloads

Controlled Denormalization
total_amount is stored in sales_order (derived data) for:
- Faster reads
- Reduced need for runtime aggregation

Consistency is maintained via triggers.

8. Security Considerations
- No raw credit card or sensitive payment data is stored.
- All constraints are enforced at the database level.
- Validation triggers prevent invalid financial values.
- Business logic in the database reduces risk of inconsistent external manipulation.

The system is designed to simulate realistic retail operations without exposing sensitive personal financial data.

9. Example Queries

Top 10 Most Expensive Products
SELECT * FROM top_10_expensive_product();

Salesperson Performance
SELECT * FROM get_salesperson_performance(3);

Monthly Orders
SELECT * FROM check_month_orders(1, 2025);

Top Products by Revenue
SELECT * FROM get_top_products_by_revenue(5);

10. How to Run the Project

Create a new PostgreSQL database:
CREATE DATABASE retail_sales_db;

Run:
- schema/schema.sql
- seed/data.sql
- Refresh materialized views if required:

REFRESH MATERIALIZED VIEW monthly_sales_performance;

The system is now ready for transactional operations and analytical queries.

11. Future Improvements
- Role-based access control (RBAC)
- Audit logging triggers
- Partitioning large sales tables
- Automated scheduled refresh for materialized views
- API layer integration (Node.js / FastAPI)
- Dockerized deployment setup
- Migration versioning (e.g., Flyway-style workflow)
- Expanded analytics dashboard layer

12. Key Learning Outcomes
- Designing normalized relational schemas
- Enforcing business rules with triggers
- Implementing reusable stored procedures
- Building analytical layers with materialized views
- Balancing normalization and performance
- Applying indexing strategies for transactional systems
- Thinking in terms of backend architecture rather than isolated SQL queries