-- BigQuery | Які підкатегорії збиткові та як часто їхні замовлення позначено як повернені?
WITH returned_orders AS (
  SELECT DISTINCT order_id
  FROM superstore.returns
  WHERE LOWER(TRIM(returned)) = 'yes'
),
performance AS (
  SELECT o.category, o.sub_category,
    SUM(o.sales) AS revenue,
    SUM(o.profit) AS total_profit,
    SUM(o.quantity) AS units,
    AVG(o.discount) AS avg_line_discount,
    COUNT(DISTINCT o.order_id) AS orders_count,
    COUNT(DISTINCT r.order_id) AS flagged_orders
  FROM superstore.orders AS o
  LEFT JOIN returned_orders AS r ON o.order_id = r.order_id
  GROUP BY o.category, o.sub_category
)
SELECT category, sub_category, units, orders_count, flagged_orders,
  ROUND(100 * SAFE_DIVIDE(flagged_orders, orders_count), 2) AS flagged_order_pct,
  ROUND(revenue, 2) AS revenue,
  ROUND(total_profit, 2) AS profit,
  ROUND(100 * SAFE_DIVIDE(total_profit, revenue), 2) AS margin_pct,
  ROUND(SAFE_DIVIDE(total_profit, units), 2) AS profit_per_unit,
  ROUND(100 * avg_line_discount, 2) AS avg_line_discount_pct,
  ROUND(100 * SAFE_DIVIDE(revenue, SUM(revenue) OVER (PARTITION BY category)), 2) AS revenue_share_in_category_pct,
  DENSE_RANK() OVER (PARTITION BY category ORDER BY total_profit DESC) AS profit_rank_in_category,
  total_profit < 0 AS is_loss
FROM performance
ORDER BY category, profit_rank_in_category;
