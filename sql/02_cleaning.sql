

-- 02_cleaning.sql : data checks, decisions and views
-- Run after 01_setup.sql

USE olist;



-- ---------- CHECKS ON ORDERS ----------

-- current status of all orders
SELECT order_status, COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- first and last purchase date:
select MAX(order_purchase_timestamp) AS last_purchase,
       MIN(order_purchase_timestamp) AS first_purchase
from orders;

-- orders per month:
select COUNT(*) AS purchases, DATE_FORMAT(order_purchase_timestamp, '%Y-%m') as Yr_month
from orders
group by Yr_month
Order by Yr_month DESC;

-- Decision 1: I count only delivered orders as sales (97% of all orders),
-- because the others were cancelled, unavailable or not yet completed.

-- Decision 2: For monthly trends I use Jan 2017 to Aug 2018, because the
-- months outside this range have missing or very few orders (incomplete data).

-- Missing delivery dates:
SELECT COUNT(*) AS missing_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- Decision 3: 8 delivered orders have no delivery date. I keep them in revenue
-- (the sale happened) but exclude them from delivery time (it can't be calculated).

-- View for total delivered orders:

CREATE OR REPLACE VIEW delivered_orders AS
SELECT *
FROM orders
WHERE order_status = 'delivered';

SELECT COUNT(*) FROM delivered_orders;                           -- 96478

-- View for products and their category:

CREATE OR REPLACE VIEW products_clean AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM products p
LEFT JOIN category_translation t
  ON p.product_category_name = t.product_category_name;

SELECT COUNT(*) FROM products_clean;                             -- 32951
SELECT COUNT(*) FROM products_clean WHERE category = 'unknown';  -- 610