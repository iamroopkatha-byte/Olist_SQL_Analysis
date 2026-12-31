-- 03_analysis.sql : six business questions
-- Run after 02_cleaning.sql

USE olist;

-- ---------- Q1: Are revenue and orders growing month on month?

-- Decision 4: revenue = SUM(price), excluding freight (a delivery charge)

WITH monthly AS (
  SELECT DATE_FORMAT(d.order_purchase_timestamp, '%Y-%m') AS yr_month,
         COUNT(DISTINCT d.order_id) AS total_orders,
         SUM(oi.price)              AS sum_price
  FROM delivered_orders AS d
  JOIN order_items AS oi ON oi.order_id = d.order_id
  WHERE d.order_purchase_timestamp >= '2017-01-01'
    AND d.order_purchase_timestamp <  '2018-09-01'
  GROUP BY yr_month
)
SELECT yr_month,
       total_orders,
       sum_price,
       LAG(sum_price) OVER (ORDER BY yr_month) AS prev_rev,
       ROUND(
         (sum_price - LAG(sum_price) OVER (ORDER BY yr_month))
         / LAG(sum_price) OVER (ORDER BY yr_month) * 100
       , 2) AS growth_pct
FROM monthly
ORDER BY yr_month;

-- Insight: Revenue peaked in Nov 2017 (+52%, the month of Black Friday), then
-- levelled off between R$ 0.83M and 0.98M a month in 2018.

-- ---------- Q2: Which categories earn the most, overall and in each state?

select SUM(oi.price) AS total_rev, pc.category
from order_items AS oi
JOIN products_clean AS pc ON oi.product_id = pc.product_id
JOIN delivered_orders AS d ON d.order_id = oi.order_id
group by pc.category
order by total_rev desc
LIMIT 10; -- health_beauty tops overall

WITH state_cat AS (
SELECT c.customer_state, pc.category, SUM(oi.price) AS total_rev
from order_items AS oi
JOIN products_clean AS pc ON oi.product_id = pc.product_id
JOIN delivered_orders AS do ON do.order_id = oi.order_id
JOIN customers AS c ON c.customer_id = do.customer_id
GROUP BY c.customer_state, pc.category
),
ranked AS (
  SELECT *,
         RANK() OVER (PARTITION BY customer_state ORDER BY total_rev DESC) AS rnk
  FROM state_cat
)
SELECT *
FROM ranked
WHERE rnk <=3
ORDER BY customer_state, rnk;  -- top 3 categories for each state

-- Insight: health_beauty leads overall, but bed_bath_table leads in Sao Paulo,
-- the largest state by orders.

-- ---------- Q3: How often are deliveries late, and where?

-- Decision 5: an order is late if it arrives after the promised date. DATEDIFF ignores
-- the time, so same-day deliveries are not counted as late.

SELECT COUNT(*) AS total_orders,
SUM(CASE WHEN DATEDIFF(order_delivered_customer_date, order_estimated_delivery_date) > 0 THEN 1 ELSE 0 END) AS late_orders,
ROUND(SUM(CASE WHEN DATEDIFF(order_delivered_customer_date, order_estimated_delivery_date) > 0 THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS late_pct
FROM delivered_orders
WHERE order_delivered_customer_date IS NOT NULL;

SELECT c.customer_state, COUNT(*) AS total_orders,
SUM(CASE WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) > 0 THEN 1 ELSE 0 END) AS late_orders,
ROUND(SUM(CASE WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) > 0 THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS late_pct
FROM delivered_orders AS do
JOIN customers AS c ON c.customer_id = do.customer_id
WHERE do.order_delivered_customer_date IS NOT NULL
group by c.customer_state
order by late_pct DESC;

-- Insight: 6.8% of orders arrive late. AL has the worst rate (21.4%) but only 85 late
-- orders. RJ combines a high rate (12.1%) with high volume (1,495 late orders).

-- ---------- Q4: Do late deliveries lower review scores?

select
CASE WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) >0 THEN 'late'
ELSE 'On time' END AS del_status,
ROUND(AVG(r.review_score),2) avg_score, COUNT(*) AS total_reviews
from delivered_orders AS do
JOIN order_reviews r ON r.order_id = do.order_id
WHERE do.order_delivered_customer_date IS NOT NULL
group by del_status;

-- how late is too late
select
CASE
WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) <=0 THEN 'on-time'
WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) <=3 THEN '1-3_days_late'
WHEN DATEDIFF(do.order_delivered_customer_date, do.order_estimated_delivery_date) <=7 THEN '4-7_days_late'
ELSE '8+days_late' END AS del_status,

ROUND(AVG(r.review_score),2) avg_score, COUNT(*) AS total_reviews
from delivered_orders AS do
JOIN order_reviews r ON r.order_id = do.order_id
WHERE do.order_delivered_customer_date IS NOT NULL
group by del_status
order by avg_score desc;

-- Insight: Even 1-3 days late is associated with a full star less, and the biggest
-- drop comes after day 3 (3.29 to 2.10).

-- ---------- Q5: How many customers come back?

-- Part A: repeat rate

WITH T AS (select
customer_unique_id,
COUNT(*) AS total_orders
FROM delivered_orders AS d
JOIN customers AS c ON c.customer_id = d.customer_id
group by customer_unique_id)

select SUM(total_orders) AS no_of_orders, COUNT(*) AS total_customers,
SUM(CASE WHEN total_orders >1 THEN 1 ELSE 0 END) AS no_of_repeat_customers,
ROUND(SUM(CASE WHEN total_orders >1 THEN 1 ELSE 0 END)*100/ COUNT(customer_unique_id),2) AS pct_repeat
from T;

-- Insight: Only 3% of customers ordered again, so growth comes almost entirely
-- from new customers.

-- Part B: do repeat orders differ from first orders?

WITH order_value AS (
  SELECT order_id, SUM(price) AS order_total
  FROM order_items
  GROUP BY order_id
),
numbered AS (select c.customer_unique_id, d.order_purchase_timestamp, o.order_total,
ROW_NUMBER() OVER(Partition by c.customer_unique_id order by d.order_purchase_timestamp, d.order_id) AS order_no
from customers AS c
JOIN delivered_orders AS d  ON c.customer_id = d.customer_id
JOIN order_value AS o       ON o.order_id = d.order_id
)
select CASE WHEN order_no = 1 THEN 'first' ELSE 'repeat' END AS order_type,
       COUNT(*) AS orders,
       ROUND(AVG(order_total), 2) AS avg_value
FROM numbered
GROUP BY order_type;

-- Insight: Repeat orders are about 11% smaller (122.89 vs 137.51), so returning
-- customers do not spend more per order. Their value is the extra orders they place.

-- ---------- Q6: Who are the most valuable customers? RFM

-- Decision 6: 97% of customers have only 1 order, so frequency is used as a
-- yes/no flag (repeat or not) instead of a score.
-- Recency counts back from 2018-08-29, the date of the last delivered order.

WITH order_value AS (
SELECT order_id, SUM(price) AS order_total
FROM order_items
GROUP BY order_id
),

rfm AS(
SELECT c.customer_unique_id,
       DATEDIFF('2018-08-29', MAX(d.order_purchase_timestamp)) AS recency,
       COUNT(c.customer_unique_id)                             AS frequency,
       SUM(o.order_total)                                      AS monetary
from customers AS c
JOIN delivered_orders AS d  ON c.customer_id = d.customer_id
JOIN order_value AS o       ON o.order_id = d.order_id
GROUP BY c.customer_unique_id),

scored AS (
  SELECT *,
         NTILE(4) OVER (ORDER BY monetary DESC, customer_unique_id) AS m_group
  FROM rfm
),

segmented AS (
  SELECT *,
         CASE
           WHEN frequency > 1                   THEN 'Loyal'
           WHEN m_group = 1  AND recency <= 180  THEN 'Recent big spender'
           WHEN m_group = 1  AND recency > 180   THEN 'Lapsed big spender'
           WHEN m_group <> 1 AND recency <= 180  THEN 'Recent small spender'
           ELSE 'Lapsed small spender'
         END AS segment
  FROM scored
)

SELECT segment,
       COUNT(*)                 AS customers,
       ROUND(SUM(monetary), 2)  AS total_revenue,
       ROUND(AVG(monetary), 2)  AS avg_spend
FROM segmented
GROUP BY segment
ORDER BY total_revenue DESC;

-- Insight: Lapsed big spenders are 14% of customers but 34% of revenue.
-- Recommendation: target them first with a win-back offer.