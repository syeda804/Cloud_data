-- ================================================================================
-- HOMEWORK: CLASS 5 - CTEs, PIVOT, EXPRESSIONS & WINDOW FUNCTIONS
-- Database: BikeStores Sample Database
-- SQL Server / SSMS
-- ================================================================================

USE BikeStores;
GO

-- ================================================================================
-- SECTION A: CASE Expressions
-- ================================================================================

-- Q1: Show order status as a word instead of a number.
SELECT
    order_id,
    order_status,
    CASE
        WHEN order_status = 1 THEN 'Pending'
        WHEN order_status = 2 THEN 'Processing'
        WHEN order_status = 3 THEN 'Rejected'
        WHEN order_status = 4 THEN 'Completed'
        ELSE 'Unknown'
    END AS status_description
FROM sales.orders;
GO

-- Q2: Categorize products by price.
SELECT
    product_name,
    list_price,
    CASE
        WHEN list_price < 500 THEN 'Budget'
        WHEN list_price <= 2000 THEN 'Standard'
        ELSE 'Premium'
    END AS price_category
FROM production.products;
GO

-- Q3: Count completed and non-completed orders for each store.
SELECT
    store_id,
    COUNT(CASE WHEN order_status = 4 THEN 1 END) AS completed_count,
    COUNT(CASE WHEN order_status <> 4 THEN 1 END) AS not_completed_count
FROM sales.orders
GROUP BY store_id;
GO

-- Q4: Create a year label for each product.
SELECT
    product_name,
    model_year,
    CASE
        WHEN model_year = 2024 THEN 'New'
        WHEN model_year = 2023 THEN 'Recent'
        ELSE 'Older'
    END AS year_label
FROM production.products;
GO

-- Q5: Show whether each customer has an email address.
SELECT
    email,
    CASE
        WHEN email IS NOT NULL THEN 'Yes'
        ELSE 'No'
    END AS has_email
FROM sales.customers;
GO

-- ================================================================================
-- SECTION B: CTEs (Common Table Expressions)
-- ================================================================================

-- Q6: Show products with a price greater than 3000.
WITH high_value_products AS
(
    SELECT *
    FROM production.products
    WHERE list_price > 3000
)
SELECT *
FROM high_value_products;
GO

-- Q7: Find products that cost more than the average product price.
WITH average_price AS
(
    SELECT AVG(list_price) AS avg_price
    FROM production.products
)
SELECT
    product_name,
    list_price
FROM production.products
WHERE list_price > (SELECT avg_price FROM average_price);
GO

-- Q8: Find customers who have placed more than 5 orders.
WITH customer_order_counts AS
(
    SELECT
        customer_id,
        COUNT(order_id) AS total_orders
    FROM sales.orders
    GROUP BY customer_id
)
SELECT
    customer_id,
    total_orders
FROM customer_order_counts
WHERE total_orders > 5;
GO

-- ================================================================================
-- SECTION C: ROW_NUMBER() and RANK()
-- ================================================================================

-- Q9: Number all products from highest price to lowest price.
SELECT
    product_name,
    list_price,
    ROW_NUMBER() OVER (ORDER BY list_price DESC) AS row_number
FROM production.products;
GO

-- Q10: Number products by price within each brand.
SELECT
    brand_id,
    product_name,
    list_price,
    ROW_NUMBER() OVER
    (
        PARTITION BY brand_id
        ORDER BY list_price DESC
    ) AS rank_in_brand
FROM production.products;
GO

-- Q11: Rank all products by price. Equal prices receive the same rank.
SELECT
    product_name,
    list_price,
    RANK() OVER (ORDER BY list_price DESC) AS product_rank
FROM production.products;
GO

-- ================================================================================
-- SECTION D: Window Functions - Running Totals and Averages
-- ================================================================================

-- Q12: Calculate a running total of daily orders.
SELECT
    order_date,
    daily_order_count,
    SUM(daily_order_count) OVER (ORDER BY order_date) AS running_total
FROM
(
    SELECT
        order_date,
        COUNT(order_id) AS daily_order_count
    FROM sales.orders
    GROUP BY order_date
) AS daily_orders;
GO

-- Q13: Show each product price and the average price of its brand.
SELECT
    product_name,
    brand_id,
    list_price,
    AVG(list_price) OVER (PARTITION BY brand_id) AS brand_average_price
FROM production.products;
GO

-- Q14: Calculate the running quantity sold for each product over time.
SELECT
    oi.product_id,
    o.order_date,
    oi.quantity,
    SUM(oi.quantity) OVER
    (
        PARTITION BY oi.product_id
        ORDER BY o.order_date, o.order_id, oi.item_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_quantity
FROM sales.order_items AS oi
INNER JOIN sales.orders AS o
    ON oi.order_id = o.order_id;
GO

-- ================================================================================
-- SECTION E: LAG and LEAD
-- ================================================================================

-- Q15: Show each customer's previous order date.
SELECT
    customer_id,
    order_date,
    LAG(order_date) OVER
    (
        PARTITION BY customer_id
        ORDER BY order_date, order_id
    ) AS previous_order_date
FROM sales.orders;
GO

-- Q16: Calculate the number of days between a customer's consecutive orders.
WITH customer_orders AS
(
    SELECT
        customer_id,
        order_date,
        LAG(order_date) OVER
        (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS previous_order_date
    FROM sales.orders
)
SELECT
    customer_id,
    order_date,
    previous_order_date,
    DATEDIFF(DAY, previous_order_date, order_date) AS days_difference
FROM customer_orders;
GO

-- ================================================================================
-- SECTION F: PIVOT
-- ================================================================================

-- Q17: Show the count of each order status in separate columns for every store.
SELECT
    store_id,
    [1] AS Pending,
    [2] AS Processing,
    [3] AS Rejected,
    [4] AS Completed
FROM
(
    SELECT
        store_id,
        order_status
    FROM sales.orders
) AS source_table
PIVOT
(
    COUNT(order_status)
    FOR order_status IN ([1], [2], [3], [4])
) AS pivot_table;
GO

-- ================================================================================
-- SECTION G: Mixed Practice
-- ================================================================================

-- Q18: Categorize customers by their total spending.
WITH customer_spending AS
(
    SELECT
        c.customer_id,
        c.first_name + ' ' + c.last_name AS customer_name,
        COALESCE(SUM(oi.quantity * oi.list_price * (1 - oi.discount)), 0) AS total_spending
    FROM sales.customers AS c
    LEFT JOIN sales.orders AS o
        ON c.customer_id = o.customer_id
    LEFT JOIN sales.order_items AS oi
        ON o.order_id = oi.order_id
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
)
SELECT
    customer_name,
    CASE
        WHEN total_spending > 5000 THEN 'VIP'
        WHEN total_spending >= 1000 THEN 'Regular'
        ELSE 'New'
    END AS tier
FROM customer_spending;
GO

-- Q19: Find the top 3 most expensive products in each category and give them medals.
WITH product_ranking AS
(
    SELECT
        category_id,
        product_name,
        list_price,
        ROW_NUMBER() OVER
        (
            PARTITION BY category_id
            ORDER BY list_price DESC
        ) AS product_rank
    FROM production.products
)
SELECT
    category_id,
    product_name,
    list_price,
    CASE
        WHEN product_rank = 1 THEN 'Gold'
        WHEN product_rank = 2 THEN 'Silver'
        WHEN product_rank = 3 THEN 'Bronze'
    END AS medal
FROM product_ranking
WHERE product_rank <= 3;
GO

-- Q20: Calculate monthly revenue and compare it with the previous month.
WITH monthly_revenue AS
(
    SELECT
        YEAR(o.order_date) AS order_year,
        MONTH(o.order_date) AS order_month,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue
    FROM sales.orders AS o
    INNER JOIN sales.order_items AS oi
        ON o.order_id = oi.order_id
    GROUP BY
        YEAR(o.order_date),
        MONTH(o.order_date)
),
revenue_with_previous AS
(
    SELECT
        order_year,
        order_month,
        total_revenue,
        LAG(total_revenue) OVER
        (
            ORDER BY order_year, order_month
        ) AS previous_month_revenue
    FROM monthly_revenue
)
SELECT
    order_year,
    order_month,
    total_revenue,
    previous_month_revenue,
    total_revenue - previous_month_revenue AS monthly_growth
FROM revenue_with_previous;
GO

-- Q21: Show each product's price, its rank in its brand, and a product label.
WITH product_ranking AS
(
    SELECT
        product_name,
        brand_id,
        list_price,
        RANK() OVER
        (
            PARTITION BY brand_id
            ORDER BY list_price DESC
        ) AS product_rank
    FROM production.products
)
SELECT
    product_name,
    brand_id,
    list_price,
    product_rank,
    CASE
        WHEN product_rank = 1 THEN 'Top Product'
        ELSE 'Other'
    END AS product_label
FROM product_ranking;
GO

-- Q22: Count customers by state and customer tier using PIVOT.
WITH customer_spending AS
(
    SELECT
        c.customer_id,
        c.state,
        COALESCE(SUM(oi.quantity * oi.list_price * (1 - oi.discount)), 0) AS total_spending
    FROM sales.customers AS c
    LEFT JOIN sales.orders AS o
        ON c.customer_id = o.customer_id
    LEFT JOIN sales.order_items AS oi
        ON o.order_id = oi.order_id
    GROUP BY
        c.customer_id,
        c.state
),
customer_tier AS
(
    SELECT
        customer_id,
        state,
        CASE
            WHEN total_spending > 5000 THEN 'VIP'
            WHEN total_spending >= 1000 THEN 'Regular'
            ELSE 'New'
        END AS tier
    FROM customer_spending
)
SELECT
    state,
    [VIP],
    [Regular],
    [New]
FROM customer_tier
PIVOT
(
    COUNT(customer_id)
    FOR tier IN ([VIP], [Regular], [New])
) AS pivot_table;
GO


