-- 01_setup.sql : create and load the Olist database (MySQL)
-- Run from Terminal: mysql --local-infile=1 -u root -p
-- **Change /path/to/olist_data/ to your own folder.** (V imp)
-- Re-running this drops and rebuilds all 8 tables.

SET GLOBAL local_infile = 1;
CREATE DATABASE IF NOT EXISTS olist CHARACTER SET utf8mb4;
USE olist;

DROP TABLE IF EXISTS order_reviews, order_payments, order_items, orders;
DROP TABLE IF EXISTS customers, sellers, products, category_translation;

-- 1. customers
CREATE TABLE customers (
  customer_id              CHAR(32) PRIMARY KEY,
  customer_unique_id       CHAR(32) NOT NULL,
  customer_zip_code_prefix CHAR(5),
  customer_city            VARCHAR(50),
  customer_state           CHAR(2)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_customers_dataset.csv' -- to add
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 2. sellers
CREATE TABLE sellers (
  seller_id              CHAR(32) PRIMARY KEY,
  seller_zip_code_prefix CHAR(5),
  seller_city            VARCHAR(50),
  seller_state           CHAR(2)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_sellers_dataset.csv' -- to add
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 3. category_translation (this file uses Windows line endings)
CREATE TABLE category_translation (
  product_category_name         VARCHAR(60) PRIMARY KEY,
  product_category_name_english VARCHAR(60)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/product_category_name_translation.csv' -- to add
INTO TABLE category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

-- 4. products (blanks become NULL)
CREATE TABLE products (
  product_id                 CHAR(32) PRIMARY KEY,
  product_category_name      VARCHAR(60),
  product_name_length        INT,
  product_description_length INT,
  product_photos_qty         INT,
  product_weight_g           INT,
  product_length_cm          INT,
  product_height_cm          INT,
  product_width_cm           INT
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_products_dataset.csv' -- to add
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_id, @cat, @nlen, @dlen, @photos, @wt, @len, @ht, @wd)
SET product_category_name      = NULLIF(@cat, ''),
    product_name_length        = NULLIF(@nlen, ''),
    product_description_length = NULLIF(@dlen, ''),
    product_photos_qty         = NULLIF(@photos, ''),
    product_weight_g           = NULLIF(@wt, ''),
    product_length_cm          = NULLIF(@len, ''),
    product_height_cm          = NULLIF(@ht, ''),
    product_width_cm           = NULLIF(@wd, '');

-- 5. orders (blank dates become NULL)
CREATE TABLE orders (
  order_id                      CHAR(32) PRIMARY KEY,
  customer_id                   CHAR(32) NOT NULL,
  order_status                  VARCHAR(20),
  order_purchase_timestamp      DATETIME,
  order_approved_at             DATETIME,
  order_delivered_carrier_date  DATETIME,
  order_delivered_customer_date DATETIME,
  order_estimated_delivery_date DATETIME,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_orders_dataset.csv' -- to add
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, customer_id, order_status, order_purchase_timestamp,
 @approved, @carrier, @delivered, order_estimated_delivery_date)
SET order_approved_at             = NULLIF(@approved, ''),
    order_delivered_carrier_date  = NULLIF(@carrier, ''),
    order_delivered_customer_date = NULLIF(@delivered, '');

-- 6. order_items (one row per item in an order)
CREATE TABLE order_items (
  order_id            CHAR(32),
  order_item_id       INT,
  product_id          CHAR(32) NOT NULL,
  seller_id           CHAR(32) NOT NULL,
  shipping_limit_date DATETIME,
  price               DECIMAL(10,2),
  freight_value       DECIMAL(10,2),
  PRIMARY KEY (order_id, order_item_id),
  FOREIGN KEY (order_id)   REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id),
  FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_order_items_dataset.csv'  -- to add
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 7. order_payments (one row per payment in an order)
CREATE TABLE order_payments (
  order_id             CHAR(32),
  payment_sequential   INT,
  payment_type         VARCHAR(20),
  payment_installments INT,
  payment_value        DECIMAL(10,2),
  PRIMARY KEY (order_id, payment_sequential),
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_order_payments_dataset.csv' -- to add
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 8. order_reviews (review_id repeats, so the key needs both columns)
CREATE TABLE order_reviews (
  review_id               CHAR(32),
  order_id                CHAR(32),
  review_score            INT,
  review_comment_title    VARCHAR(100),
  review_comment_message  TEXT,
  review_creation_date    DATETIME,
  review_answer_timestamp DATETIME,
  PRIMARY KEY (review_id, order_id),
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
LOAD DATA LOCAL INFILE '/path/to/olist_data/olist_order_reviews_dataset.csv'  -- to add
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(review_id, order_id, review_score, @title, @message,
 review_creation_date, review_answer_timestamp)
SET review_comment_title   = NULLIF(@title, ''),
    review_comment_message = NULLIF(@message, '');