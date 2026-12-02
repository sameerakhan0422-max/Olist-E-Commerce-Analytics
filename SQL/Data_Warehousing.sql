USE olist_analytics;

CREATE TABLE Dim_Customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state VARCHAR(10)
);

INSERT INTO dim_customers (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM staging_customers;

SELECT COUNT(*) 
FROM dim_customers;


CREATE TABLE dim_products LIKE staging_products;

# product_id is currently defined as TEXT.
# MySQL cannot use a TEXT column as a primary key without a key length.

ALTER TABLE dim_products
MODIFY product_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_products
ADD PRIMARY KEY (product_id);

DESCRIBE dim_products;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT product_id) AS unique_products,
    SUM(product_id IS NULL) AS null_products
FROM dim_products;

INSERT INTO dim_products
SELECT *
FROM staging_products;

SELECT COUNT(*) AS total_products
FROM dim_products;

CREATE TABLE dim_sellers LIKE staging_sellers;

DESCRIBE dim_sellers;

ALTER TABLE dim_sellers
MODIFY seller_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_sellers
ADD PRIMARY KEY (seller_id);

INSERT INTO dim_sellers
SELECT *
FROM staging_sellers;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT seller_id) AS unique_sellers,
    SUM(seller_id IS NULL) AS null_sellers
FROM dim_sellers;

CREATE TABLE dim_payment LIKE staging_payments;
DESCRIBE dim_payment;

INSERT INTO dim_payment
SELECT *
FROM staging_payments;

SELECT COUNT(*) AS total_payments
FROM dim_payment;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT CONCAT(order_id, '-', payment_sequential)) AS unique_records,
    SUM(order_id IS NULL) AS null_order_ids,
    SUM(payment_sequential IS NULL) AS null_sequences
FROM dim_payment;

ALTER TABLE dim_payment
MODIFY order_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_payment
ADD PRIMARY KEY (order_id, payment_sequential);

SHOW INDEX FROM dim_payment;

SELECT * FROM dim_payment;

CREATE TABLE dim_orders LIKE staging_orders;

INSERT INTO dim_orders
SELECT *
FROM staging_orders;

SELECT COUNT(*) AS total_rows
FROM dim_orders;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT CONCAT(order_id, '-', order_item_id)) AS unique_records,
    SUM(order_id IS NULL) AS null_order_ids,
    SUM(order_item_id IS NULL) AS null_item_ids
FROM dim_orders;

DESCRIBE dim_orders;

ALTER TABLE dim_orders
MODIFY order_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_orders
ADD PRIMARY KEY (order_id, order_item_id);

SHOW INDEX FROM dim_orders;

CREATE TABLE dim_delivery LIKE staging_delivery;

INSERT INTO dim_delivery
SELECT *
FROM staging_delivery;

SELECT COUNT(*) AS total_rows
FROM dim_delivery;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_order_ids,
    SUM(order_id IS NULL) AS null_order_ids
FROM dim_delivery;

DESCRIBE dim_delivery;

ALTER TABLE dim_delivery
MODIFY order_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_delivery
ADD PRIMARY KEY (order_id);

DESCRIBE dim_delivery;

CREATE TABLE dim_geolocation LIKE staging_geolocation;

INSERT INTO dim_geolocation
SELECT *
FROM staging_geolocation;

SELECT COUNT(*) AS total_rows
FROM dim_geolocation;

SELECT * FROM dim_geolocation;

SELECT *
FROM staging_orders
WHERE order_id = "044cd7ffb6a41e6e5513c6595a2893ca";

WITH cte AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
           ) AS rnk
    FROM staging_reviews
)
SELECT *
FROM cte
WHERE rnk > 2;

CREATE TABLE dim_reviews LIKE staging_reviews;

insert into dim_reviews (
select review_id, order_id, review_score, review_comment_title, review_comment_message,review_creation_date, review_answer_timestamp
from (
    select *, row_number() over(partition by order_id) as rnk
    from staging_reviews
) as a
where rnk<2);

SELECT COUNT(*) FROM dim_reviews;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_order_ids,
    SUM(order_id IS NULL) AS null_order_ids
FROM dim_reviews;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT CONCAT(review_id, '-', order_id)) AS unique_records,
    SUM(review_id IS NULL) AS null_review_ids,
    SUM(order_id IS NULL) AS null_order_ids
FROM dim_reviews;

DESCRIBE dim_reviews;

ALTER TABLE dim_reviews
MODIFY review_id VARCHAR(50) NOT NULL,
MODIFY order_id VARCHAR(50) NOT NULL;

ALTER TABLE dim_reviews
ADD PRIMARY KEY (order_id);

SHOW INDEX FROM dim_reviews;

TRUNCATE dim_payment;

INSERT INTO dim_payment (
    SELECT
        order_id,
        payment_sequential,
        payment_type,
        payment_installments,
        total_payment
    FROM (
        SELECT
            order_id,
            payment_sequential,
            payment_type,
            payment_installments,
            SUM(payment_value) OVER(PARTITION BY order_id) AS total_payment,
            ROW_NUMBER() OVER(PARTITION BY order_id) AS cst_rnk
        FROM staging_payments
    ) AS a
    WHERE cst_rnk < 2
);