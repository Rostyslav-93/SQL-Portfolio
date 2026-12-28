-- BigQuery | Як змінюються продажі та прибуток?
-- У Superstore є всі 48 місяців без пропусків.
WITH monthly AS (
  SELECT
    DATE_TRUNC(order_date, MONTH) AS month_start,
    COUNT(DISTINCT order_id) AS orders_count,
    SUM(sales) AS revenue,
    SUM(profit) AS monthly_profit
  FROM superstore.orders
  GROUP BY month_start
),
comparison AS (
  SELECT
    *,
    LAG(revenue) OVER (ORDER BY month_start) AS prev_revenue,
    LAG(monthly_profit) OVER (ORDER BY month_start) AS prev_profit,
    LAG(revenue, 12) OVER (ORDER BY month_start) AS year_ago,
    SUM(revenue) OVER (ORDER BY month_start ROWS UNBOUNDED PRECEDING) AS cumulative,
    AVG(revenue) OVER (ORDER BY month_start ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rolling_avg,
    ROW_NUMBER() OVER (ORDER BY month_start) AS month_number
  FROM monthly
)
SELECT
  month_start, orders_count,
  ROUND(revenue, 2) AS revenue,
  ROUND(monthly_profit, 2) AS profit,
  ROUND(100 * SAFE_DIVIDE(monthly_profit, revenue), 2) AS margin_pct,
  ROUND(SAFE_DIVIDE(revenue, orders_count), 2) AS avg_order_value,
  ROUND(prev_revenue, 2) AS previous_revenue,
  ROUND(100 * SAFE_DIVIDE(revenue - prev_revenue, prev_revenue), 2) AS revenue_mom_pct,
  ROUND(monthly_profit - prev_profit, 2) AS profit_change,
  -- Для збиткової або нульової бази показуємо лише абсолютну зміну.
  CASE WHEN prev_profit > 0 THEN
    ROUND(100 * SAFE_DIVIDE(monthly_profit - prev_profit, prev_profit), 2)
  END AS profit_mom_pct,
  ROUND(cumulative, 2) AS cumulative_revenue,
  CASE WHEN month_number >= 3 THEN ROUND(rolling_avg, 2) END AS moving_avg_3m,
  ROUND(100 * SAFE_DIVIDE(revenue - year_ago, year_ago), 2) AS revenue_yoy_pct
FROM comparison
ORDER BY month_start;
