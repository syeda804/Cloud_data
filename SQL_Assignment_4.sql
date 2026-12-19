USE BikeStores;
GO

-- =============================================================================
-- SECTION A: DATA TYPES & CONSTRAINTS
-- =============================================================================

-- Q1: DECIMAL(5,3) is suitable for a weight such as 2.500 kg.
-- It allows 5 digits in total and 3 digits after the decimal.
-- Example: 2.500. Maximum positive value is 99.999.

-- Q2: ZIP code is VARCHAR because it can start with zero, e.g. '01234'.
-- INT removes the starting zero. ZIP code is a label, not a number for calculation.

-- Q3: Yes, TINYINT is a good choice.
-- TINYINT stores values from 0 to 255, so 1, 2, 3 and 4 fit.
-- INT is larger than needed.

-- Q4: INSERT rating = 0 will fail.
-- The CHECK constraint only allows values from 1 to 5.

-- Q5: Email is usually unique for each staff member.
-- Phone numbers may be shared, so phone does not always need to be unique.


-- =============================================================================
-- SECTION B: DDL (CREATE, ALTER, DROP)
-- =============================================================================

-- Q6: Create loyalty_programs table.

CREATE TABLE sales.loyalty_programs
(
    program_id INT IDENTITY(1,1) PRIMARY KEY,
    program_name VARCHAR(100) NOT NULL UNIQUE,
    discount_rate DECIMAL(3,2) NOT NULL DEFAULT 0.05
        CHECK (discount_rate BETWEEN 0.00 AND 0.50),
    start_date DATE NOT NULL DEFAULT GETDATE(),
    end_date DATE NULL
);
GO

-- Q7: Add loyalty_program_id column in customers.

ALTER TABLE sales.customers
ADD loyalty_program_id INT NULL;
GO

-- Q8: Add FOREIGN KEY.

ALTER TABLE sales.customers
ADD CONSTRAINT FK_customers_loyalty_programs
FOREIGN KEY (loyalty_program_id)
REFERENCES sales.loyalty_programs(program_id);
GO

-- Q9: Change zip_code from VARCHAR(5) to VARCHAR(10).

ALTER TABLE sales.customers
ALTER COLUMN zip_code VARCHAR(10) NULL;
GO

-- Q10: Add birth_date if it does not exist, then drop it.

IF COL_LENGTH('sales.customers', 'birth_date') IS NULL
BEGIN
    ALTER TABLE sales.customers
    ADD birth_date DATE NULL;
END;
GO

ALTER TABLE sales.customers
DROP COLUMN birth_date;
GO

-- Q11: Create product_reviews table.

CREATE TABLE production.product_reviews
(
    review_id INT IDENTITY(1,1) PRIMARY KEY,
    product_id INT NOT NULL,
    customer_id INT NOT NULL,
    rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text VARCHAR(1000) NULL,
    review_date DATE DEFAULT GETDATE(),

    FOREIGN KEY (product_id)
        REFERENCES production.products(product_id),

    FOREIGN KEY (customer_id)
        REFERENCES sales.customers(customer_id)
);
GO


-- =============================================================================
-- SECTION C: INSERT STATEMENTS
-- =============================================================================

-- Q12: Insert Santa Cruz brand.
-- brand_id is IDENTITY, so SQL Server creates it automatically.

INSERT INTO production.brands (brand_name)
VALUES ('Santa Cruz');
GO

-- Q13: Insert three categories in one query.

INSERT INTO production.categories (category_name)
VALUES ('Mountain'), ('Road'), ('Hybrid');
GO

-- Q14: Insert Santa Cruz Bronson.
-- The subqueries find the brand_id and category_id by their names.

INSERT INTO production.products
    (product_name, brand_id, category_id, model_year, list_price)
VALUES
(
    'Santa Cruz Bronson',
    (SELECT brand_id
     FROM production.brands
     WHERE brand_name = 'Santa Cruz'),

    (SELECT category_id
     FROM production.categories
     WHERE category_name = 'Mountain'),

    2025,
    4299.99
);
GO

-- Q15: Create backup table and copy California customers.
-- SELECT INTO creates the new table and copies matching rows.

SELECT *
INTO sales.ca_customers_backup
FROM sales.customers
WHERE state = 'CA';
GO


-- =============================================================================
-- SECTION D: UPDATE STATEMENTS
-- =============================================================================

-- Q16: Update phone number of customer 10.

UPDATE sales.customers
SET phone = '(555) 123-4567'
WHERE customer_id = 10;
GO

-- Q17: Increase Road category product prices by 8%.

UPDATE production.products
SET list_price = list_price * 1.08
WHERE category_id =
(
    SELECT category_id
    FROM production.categories
    WHERE category_name = 'Road'
);
GO

-- Q18: Set shipped_date 3 days after order_date.

UPDATE sales.orders
SET shipped_date = DATEADD(DAY, 3, order_date)
WHERE order_status = 4
  AND shipped_date IS NULL;
GO

-- Q19: Set manager_id = 5 for staff at store 1.
-- Staff member 5 is excluded because a manager should not manage themselves.

UPDATE sales.staffs
SET manager_id = 5
WHERE store_id = 1
  AND staff_id <> 5;
GO

-- Q20: Update discount for order 100, item 2.

UPDATE sales.order_items
SET discount = 0.15
WHERE order_id = 100
  AND item_id = 2;
GO


-- =============================================================================
-- SECTION E: DELETE STATEMENTS
-- =============================================================================

-- Q21: Delete Santa Cruz Bronson first, then delete Santa Cruz brand.
-- The product must be deleted first because it refers to the brand.

DELETE FROM production.products
WHERE product_name = 'Santa Cruz Bronson';

DELETE FROM production.brands
WHERE brand_name = 'Santa Cruz';
GO

-- Q22: Delete order_items where quantity is zero.

DELETE FROM sales.order_items
WHERE quantity = 0;
GO

-- Q23: Delete customers who have never placed an order.

DELETE FROM sales.customers
WHERE NOT EXISTS
(
    SELECT 1
    FROM sales.orders
    WHERE sales.orders.customer_id = sales.customers.customer_id
);
GO

-- Q24: Delete products with price above 10000 and model year before 2020.
-- Products used in order_items cannot be deleted while those order records exist.
-- This query deletes only matching products that have never been ordered.

DELETE FROM production.products
WHERE list_price > 10000
  AND model_year < 2020
  AND product_id NOT IN
  (
      SELECT product_id
      FROM sales.order_items
  );
GO

-- Q25: Remove the foreign key, the column added in Q7, and the table from Q6.

ALTER TABLE sales.customers
DROP CONSTRAINT FK_customers_loyalty_programs;
GO

ALTER TABLE sales.customers
DROP COLUMN loyalty_program_id;
GO

DROP TABLE sales.loyalty_programs;
GO


-- =============================================================================
-- SECTION F: COMBINED & CHALLENGE QUESTIONS
-- =============================================================================

-- Q26: One transaction: create store, add 3 staff, add 100 units of product 1.
-- If any statement fails, ROLLBACK cancels all changes.

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO sales.stores
        (store_name, phone, email, street, city, state, zip_code)
    VALUES
        ('Downtown LA', '555-0100', 'downtownla@example.com',
         '100 Main Street', 'Los Angeles', 'CA', '90001');

    DECLARE @store_id INT;
    SET @store_id = SCOPE_IDENTITY();

    INSERT INTO sales.staffs
        (first_name, last_name, email, phone, active, store_id, manager_id)
    VALUES
        ('Ali', 'Khan', 'ali.downtown@example.com', '555-0101', 1, @store_id, NULL),
        ('Sara', 'Ahmed', 'sara.downtown@example.com', '555-0102', 1, @store_id, NULL),
        ('Ahmed', 'Ali', 'ahmed.downtown@example.com', '555-0103', 1, @store_id, NULL);

    INSERT INTO production.stocks (store_id, product_id, quantity)
    VALUES (@store_id, 1, 100);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    PRINT 'Error: Transaction rolled back.';
END CATCH;
GO

-- Q27: Add tax_amount column and calculate tax.

ALTER TABLE sales.order_items
ADD tax_amount DECIMAL(8,2) DEFAULT 0.00;
GO

UPDATE sales.order_items
SET tax_amount = list_price * quantity * discount * 0.08;
GO

-- Q28: Show duplicate emails, keeping the smallest customer_id.
-- First run this SELECT to identify duplicate rows.

SELECT *
FROM sales.customers
WHERE customer_id NOT IN
(
    SELECT MIN(customer_id)
    FROM sales.customers
    GROUP BY email
);
GO

-- Delete duplicate email rows, keeping the smallest customer_id.
-- Check related foreign keys before deleting customer records.

DELETE FROM sales.customers
WHERE customer_id NOT IN
(
    SELECT MIN(customer_id)
    FROM sales.customers
    GROUP BY email
);
GO

-- Q29: Archive orders from 2020 or older, then delete them.
-- order_items are archived and deleted first because they reference orders.

SELECT *
INTO sales.orders_archive
FROM sales.orders
WHERE order_date < '2021-01-01';
GO

SELECT oi.*
INTO sales.order_items_archive
FROM sales.order_items AS oi
INNER JOIN sales.orders AS o
    ON oi.order_id = o.order_id
WHERE o.order_date < '2021-01-01';
GO

DELETE FROM sales.order_items
WHERE order_id IN
(
    SELECT order_id
    FROM sales.orders
    WHERE order_date < '2021-01-01'
);
GO

DELETE FROM sales.orders
WHERE order_date < '2021-01-01';
GO

-- Q30: Add CHECK constraint for list_price and model_year.

ALTER TABLE production.products
ADD CONSTRAINT CK_products_price_model_year
CHECK
(
    list_price >= 0
    AND model_year BETWEEN 1900 AND YEAR(GETDATE()) + 1
);
GO

