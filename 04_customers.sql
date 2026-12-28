-- BigQuery | Хто приносить найбільше прибутку і як часто купує?
-- Об'єднуємо товарні рядки до рівня замовлення перед LAG.
WITH purchases AS (
  SELECT customer_id, order_id, order_date,
         SUM(sales) AS order_sales, SUM(profit) AS order_profit
  FROM superstore.orders
  GROUP BY customer_id, order_id, order_date
),
history AS (
  SELECT *,
    LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS previous_date,
    MAX(order_date) OVER () AS snapshot_date
  FROM purchases
),
customers AS (
  SELECT customer_id,
    COUNT(*) AS orders_count,
    SUM(order_sales) AS revenue,
    SUM(order_profit) AS total_profit,
    AVG(order_sales) AS avg_order_value,
    MIN(order_date) AS first_purchase,
    MAX(order_date) AS last_purchase,
    AVG(DATE_DIFF(order_date, previous_date, DAY)) AS avg_gap_days,
    DATE_DIFF(MAX(snapshot_date), MAX(order_date), DAY) AS days_since_last_order
  FROM history
  GROUP BY customer_id
),
ranked AS (
  SELECT *,
    DENSE_RANK() OVER (ORDER BY total_profit DESC) AS profit_rank,
    PERCENT_RANK() OVER (ORDER BY total_profit DESC) AS relative_rank
  FROM customers
)
SELECT customer_id, orders_count, first_purchase, last_purchase,
  days_since_last_order, ROUND(avg_gap_days, 1) AS avg_gap_days,
  ROUND(revenue, 2) AS revenue, ROUND(total_profit, 2) AS profit,
  ROUND(avg_order_value, 2) AS avg_order_value,
  ROUND(100 * SAFE_DIVIDE(revenue, SUM(revenue) OVER ()), 4) AS revenue_share_pct,
  profit_rank,
  CASE WHEN total_profit < 0 THEN 'Loss'
       WHEN total_profit = 0 THEN 'Break-even'
       WHEN relative_rank < 0.10 THEN 'Top 10%'
       ELSE 'Other profitable' END AS profit_segment
FROM ranked
ORDER BY profit_rank, customer_id;
