-- BigQuery | Яку частку доходу приносить кожен континент?
-- Рахуємо сесії, дохід та акаунти окремо, щоб уникнути множення рядків.
WITH continent_sessions AS (
  SELECT continent, COUNT(DISTINCT ga_session_id) AS session_cnt
  FROM `data-analytics-mate.DA.session_params`
  GROUP BY continent
),
continent_revenue AS (
  -- Загальний дохід враховує всі типи пристроїв.
  SELECT
    sp.continent,
    SUM(p.price) AS revenue,
    SUM(CASE WHEN sp.device = 'mobile' THEN p.price ELSE 0 END) AS revenue_from_mobile,
    SUM(CASE WHEN sp.device = 'desktop' THEN p.price ELSE 0 END) AS revenue_from_desktop
  FROM `data-analytics-mate.DA.order` AS o
  JOIN `data-analytics-mate.DA.product` AS p ON o.item_id = p.item_id
  JOIN `data-analytics-mate.DA.session` AS s ON o.ga_session_id = s.ga_session_id
  JOIN `data-analytics-mate.DA.session_params` AS sp ON s.ga_session_id = sp.ga_session_id
  GROUP BY sp.continent
),
continent_accounts AS (
  SELECT
    sp.continent,
    COUNT(DISTINCT a.id) AS account_cnt,
    COUNT(DISTINCT CASE WHEN a.is_verified = 1 THEN a.id END) AS verified_account_cnt
  FROM `data-analytics-mate.DA.account` AS a
  JOIN `data-analytics-mate.DA.account_session` AS acs ON a.id = acs.account_id
  JOIN `data-analytics-mate.DA.session_params` AS sp ON acs.ga_session_id = sp.ga_session_id
  GROUP BY sp.continent
),
revenue_with_total AS (
  SELECT *, SUM(revenue) OVER () AS total_revenue
  FROM continent_revenue
)
-- Зберігаємо континенти з продажами, навіть якщо немає акаунтів.
SELECT
  r.continent, r.revenue, r.revenue_from_mobile, r.revenue_from_desktop,
  r.total_revenue,
  ROUND(100 * SAFE_DIVIDE(r.revenue, r.total_revenue), 2) AS revenue_share_pct,
  COALESCE(a.account_cnt, 0) AS account_cnt,
  COALESCE(a.verified_account_cnt, 0) AS verified_account_cnt,
  s.session_cnt
FROM revenue_with_total AS r
LEFT JOIN continent_accounts AS a ON r.continent = a.continent
LEFT JOIN continent_sessions AS s ON r.continent = s.continent
ORDER BY r.revenue DESC;
