-- ============================================================
-- HOMEWORK: Indexes & Stored Procedures
-- Topic: SQL Indexes + Stored Procedures
-- Database: BikeStores Sample Database
-- SQL Server / SSMS
-- ============================================================

USE BikeStores;
GO

-- ============================================================
-- PART A: INDEXES
-- ============================================================

-- Q1. Create a non-clustered index on last_name.
-- This SELECT can benefit from the index because it filters by last_name.
CREATE NONCLUSTERED INDEX IX_customers_last_name
ON sales.customers (last_name);
GO

SELECT
    customer_id,
    first_name,
    last_name,
    email
FROM sales.customers
WHERE last_name = 'Smith';
GO

-- Q2. Create a composite index on customer_id and order_date.
-- This SELECT filters using both columns in the index.
CREATE NONCLUSTERED INDEX IX_orders_customer_id_order_date
ON sales.orders (customer_id, order_date);
GO

SELECT
    order_id,
    customer_id,
    order_date,
    order_status
FROM sales.orders
WHERE customer_id = 1
  AND order_date >= '2018-01-01'
  AND order_date < '2019-01-01';
GO

-- Q3. A unique index on phone_number may fail if duplicate phone
-- numbers already exist. In SQL Server, a normal unique index also
-- allows only one NULL value.
-- It is safe only if every phone number is unique and the data meets
-- the NULL rule (for example, phone_number is NOT NULL).
-- If multiple NULL values are allowed, a filtered unique index can
-- be used to enforce uniqueness only for non-NULL phone numbers.
GO

-- Q4. Index decisions:
-- order_id: SHOULD have an index. It is the Primary Key and is
-- normally indexed automatically (often as a clustered index).
--
-- status: Usually should NOT have a normal index by itself because
-- it has only 3 different values. The index may not help much.
--
-- customer_id: SHOULD usually have an index because it is a
-- Foreign Key and is often used in joins and searches. SQL Server
-- does not automatically create an index for a Foreign Key.
--
-- notes: SHOULD NOT normally have a regular index because it is
-- free text and is rarely searched. Full-text search can be
-- considered if searching notes becomes a real requirement.
GO

-- Q5. Check existing indexes on production.products.
EXEC sp_helpindex 'production.products';
GO

-- Output explanation:
-- index_name: Name of the index.
-- index_description: Type and properties of the index.
-- index_keys: Column or columns included in the index key.
GO

-- ============================================================
-- PART B: STORED PROCEDURES
-- ============================================================

-- Q6. Create a procedure to return all orders for one customer.
CREATE PROCEDURE sp_GetCustomerOrders
    @CustomerID INT
AS
BEGIN
    SELECT
        order_id,
        order_date,
        order_status
    FROM sales.orders
    WHERE customer_id = @CustomerID;
END;
GO

-- Test Q6.
EXEC sp_GetCustomerOrders @CustomerID = 1;
GO

-- Q7. Modify the procedure to show a message if no orders are found.
ALTER PROCEDURE sp_GetCustomerOrders
    @CustomerID INT
AS
BEGIN
    IF EXISTS
    (
        SELECT 1
        FROM sales.orders
        WHERE customer_id = @CustomerID
    )
    BEGIN
        SELECT
            order_id,
            order_date,
            order_status
        FROM sales.orders
        WHERE customer_id = @CustomerID;
    END
    ELSE
    BEGIN
        SELECT 'No orders found for this customer' AS message;
    END
END;
GO

-- Test Q7 with a customer ID that has orders.
EXEC sp_GetCustomerOrders @CustomerID = 1;
GO

-- Test Q7 with an ID that is unlikely to exist.
EXEC sp_GetCustomerOrders @CustomerID = -1;
GO

-- Q8. Create a procedure to find products by category and maximum price.
CREATE PROCEDURE sp_ProductsByCategory
    @CategoryID INT,
    @MaxPrice DECIMAL(10,2) = 9999
AS
BEGIN
    SELECT
        product_id,
        product_name,
        category_id,
        list_price
    FROM production.products
    WHERE category_id = @CategoryID
      AND list_price <= @MaxPrice
    ORDER BY list_price ASC;
END;
GO

-- Test Q8 using the default maximum price.
EXEC sp_ProductsByCategory @CategoryID = 1;
GO

-- Test Q8 using a maximum price supplied by the user.
EXEC sp_ProductsByCategory @CategoryID = 1, @MaxPrice = 2000;
GO

-- ============================================================
-- PART C: MIXED / THINK QUESTIONS
-- ============================================================

-- Q9. Two ways to improve a slow procedure on a large table:
-- 1. Create a suitable composite non-clustered index on
--    (store_id, order_date), because the procedure filters by both
--    columns. Check the execution plan to confirm the index is used.
-- 2. Improve the procedure query: return only the columns needed,
--    use proper date range filters, and avoid functions on the
--    filtered columns so SQL Server can use the index efficiently.
GO

-- Q10. Creating indexes on every column is a bad idea.
-- Indexes need extra storage space. Every INSERT, UPDATE, and DELETE
-- may also need to update the indexes, which can make data changes
-- slower. Too many indexes can make it harder for SQL Server to
-- choose an efficient execution plan. Create indexes only on
-- columns that are commonly used for searching, joining, or sorting.
GO

-- ============================================================
-- END OF HOMEWORK
-- ============================================================
