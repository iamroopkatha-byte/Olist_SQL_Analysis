# Olist E-commerce Analysis (SQL)

Olist is a Brazilian marketplace that connects small sellers to online shoppers. This project uses SQL to answer one question: **where is Olist's growth coming from, and what is holding it back?**

**Tools:** MySQL, MySQL Workbench
**SQL used:** joins, CTEs, views, window functions (`LAG`, `RANK`, `ROW_NUMBER`, `NTILE`), `CASE`, date functions

## Key findings

1. **Growth has levelled off.** Monthly revenue rose from R$ 0.11M in January 2017 to a peak of R$ 0.99M in November 2017, then stayed between R$ 0.83M and R$ 0.98M in 2018.
2. **Only 3% of customers ordered again.** Growth depends almost entirely on finding new customers.
3. **Late orders go with unhappy customers.** Late orders average 2.27 stars, against 4.29 for orders that arrive on time.
4. **A third of revenue came from customers who have gone quiet.** Lapsed big spenders are 14% of customers but 34% of revenue.

## Recommendations

| # | Action | Evidence |
|---|---|---|
| 1 | Send lapsed big spenders a win-back offer | 12,761 customers, with an average spend of R$ 350 |
| 2 | Contact customers before an order is more than 3 days late, and include a gift coupon or discount as an apology | The average score falls from 3.29 (1-3 days late) to 2.10 (4-7 days late) |
| 3 | Fix deliveries in Rio de Janeiro first | 12.1% of orders are late, with 1,495 late orders in total |
| 4 | Give first-time buyers a coupon for their next order, and test a discounted subscription for products people buy regularly, such as skincare and groceries | 97% of customers bought only once, and health_beauty is the top category by revenue |

## Data

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle: about 100,000 real, anonymised orders from 2016 to 2018. This project uses 8 of the 9 tables. Geolocation is not used.

```mermaid
erDiagram
    customers ||--o{ orders : places
    orders ||--o{ order_items : contains
    orders ||--o{ order_payments : "paid by"
    orders ||--o{ order_reviews : receives
    products ||--o{ order_items : "sold in"
    sellers ||--o{ order_items : fulfils
    category_translation |o--o{ products : translates
```

## Data decisions

| Decision | Reason |
|---|---|
| Only `delivered` orders count as sales | They are 97% of orders. The rest were cancelled, unavailable or not yet completed |
| Monthly trends cover January 2017 to August 2018 | Months outside this range have missing or very few orders |
| 8 delivered orders with no delivery date are kept in revenue but left out of delivery time | The sale happened, but the time taken cannot be calculated |
| Revenue is the sum of item prices, without freight | Freight is a delivery charge |
| An order is late if it arrives after the promised **date**, ignoring the time | Promised dates are stored as midnight, so same-day deliveries would wrongly count as late |
| People are counted with `customer_unique_id` | `customer_id` is new for every order |

## Analysis

### 1. Are revenue and orders growing?

Revenue grew quickly through 2017 and jumped 52% in November 2017, the month of Black Friday. It fell 26.5% in December, then levelled off in 2018.

### 2. Which categories earn the most?

| Rank | Category | Revenue (R$) |
|---|---|---|
| 1 | health_beauty | 1,233,132 |
| 2 | watches_gifts | 1,166,177 |
| 3 | bed_bath_table | 1,023,435 |

The leader changes by state. In São Paulo, the largest state by orders, bed_bath_table comes first and health_beauty second.

### 3. How often are deliveries late, and where?

6.8% of orders arrive late (6,534 of 96,470).

| State | Orders | Late % |
|---|---|---|
| Alagoas (AL) | 397 | 21.4 |
| Maranhão (MA) | 717 | 17.4 |
| Rio de Janeiro (RJ) | 12,350 | 12.1 |
| São Paulo (SP) | 40,494 | 4.5 |

Alagoas has the highest rate, but only 85 late orders. Rio de Janeiro combines a high rate with high volume.

### 4. Do late deliveries go with lower review scores?

| Delivery | Reviews | Average score |
|---|---|---|
| On time | 89,944 | 4.29 |
| 1-3 days late | 1,856 | 3.29 |
| 4-7 days late | 1,756 | 2.10 |
| 8+ days late | 2,797 | 1.70 |

### 5. How many customers come back?

Only 2,801 of 93,358 customers (3.0%) ordered more than once. Repeat orders are also smaller, averaging R$ 122.89 against R$ 137.51 for first orders.

### 6. Who are the most valuable customers?

Customers are grouped using an adapted RFM (recency, frequency, monetary) method. Because 97% of customers have only one order, frequency is used as a yes/no flag instead of a score.

| Segment | Customers | Revenue (R$) | Share of revenue |
|---|---|---|---|
| Lapsed big spender | 12,761 | 4,464,627 | 33.8% |
| Recent big spender | 8,900 | 3,183,080 | 24.1% |
| Lapsed small spender | 40,807 | 2,843,259 | 21.5% |
| Recent small spender | 28,089 | 2,002,123 | 15.1% |
| Loyal | 2,801 | 728,409 | 5.5% |

*Big spender* = top 25% by total spend. *Recent* = ordered in the last 180 days of the data. *Loyal* = more than one order.

## Limitations

- The link between late delivery and review scores is an association, not proof of cause.
- The 180-day cut-off is my own choice. "Lapsed" covers a longer period than "recent", so those groups are naturally larger.
- The data has no costs or marketing spend, so profit and the cost of winning customers cannot be measured.
- The data ends in 2018.

## How to run

1. Download the dataset from Kaggle and unzip it.
2. In `sql/01_setup.sql`, change the file paths to your own folder.
3. Connect with `mysql --local-infile=1 -u root -p` and run the scripts in order.

```
├── README.md
└── sql/
    ├── 01_setup.sql       create the tables and load the data
    ├── 02_cleaning.sql    data checks, decisions and views
    └── 03_analysis.sql    the six business questions
```

## Author

Roopkatha Datta Chakraborty · [LinkedIn](https://www.linkedin.com/in/roopkatha-datta/)
