-- BigQuery | Які країни входять до топ-10 за реєстраціями або кількістю надісланих листів?
-- Очікуємо один запис сесії реєстрації на акаунт.
WITH registrations AS (
  SELECT
    a.id AS account_id,
    s.date AS registration_date,
    sp.country,
    a.send_interval,
    a.is_verified,
    a.is_unsubscribed
  FROM `data-analytics-mate.DA.account` AS a
  JOIN `data-analytics-mate.DA.account_session` AS acs ON a.id = acs.account_id
  JOIN `data-analytics-mate.DA.session` AS s USING (ga_session_id)
  JOIN `data-analytics-mate.DA.session_params` AS sp USING (ga_session_id)
),
account_metrics AS (
  SELECT
    registration_date AS metric_date, country, send_interval, is_verified, is_unsubscribed,
    COUNT(DISTINCT account_id) AS account_cnt,
    0 AS sent_msg, 0 AS open_msg, 0 AS visit_msg
  FROM registrations
  GROUP BY registration_date, country, send_interval, is_verified, is_unsubscribed
),
email_metrics AS (
  -- Відкриття й переходи відносимо до дати надсилання листа.
  SELECT
    DATE_ADD(r.registration_date, INTERVAL es.sent_date DAY) AS metric_date,
    r.country, r.send_interval, r.is_verified, r.is_unsubscribed,
    0 AS account_cnt,
    COUNT(DISTINCT es.id_message) AS sent_msg,
    COUNT(DISTINCT eo.id_message) AS open_msg,
    COUNT(DISTINCT ev.id_message) AS visit_msg
  FROM registrations AS r
  JOIN `data-analytics-mate.DA.email_sent` AS es ON r.account_id = es.id_account
  LEFT JOIN `data-analytics-mate.DA.email_open` AS eo ON es.id_message = eo.id_message
  LEFT JOIN `data-analytics-mate.DA.email_visit` AS ev ON es.id_message = ev.id_message
  GROUP BY metric_date, r.country, r.send_interval, r.is_verified, r.is_unsubscribed
),
combined AS (
  SELECT * FROM account_metrics
  UNION ALL
  SELECT * FROM email_metrics
),
daily_metrics AS (
  -- Один рядок на дату, країну та сегмент.
  SELECT
    metric_date, country, send_interval, is_verified, is_unsubscribed,
    SUM(account_cnt) AS account_cnt, SUM(sent_msg) AS sent_msg,
    SUM(open_msg) AS open_msg, SUM(visit_msg) AS visit_msg
  FROM combined
  GROUP BY metric_date, country, send_interval, is_verified, is_unsubscribed
),
country_totals AS (
  SELECT country,
    SUM(account_cnt) AS total_country_account_cnt,
    SUM(sent_msg) AS total_country_sent_cnt
  FROM daily_metrics
  GROUP BY country
),
ranked_country AS (
  SELECT *,
    RANK() OVER (ORDER BY total_country_account_cnt DESC) AS rank_total_country_account_cnt,
    RANK() OVER (ORDER BY total_country_sent_cnt DESC) AS rank_total_country_sent_cnt
  FROM country_totals
)
-- Підсумки країни повторюються для кожного сегмента. Не додавайте їх повторно.
SELECT
  d.metric_date AS date, d.country, d.send_interval, d.is_verified, d.is_unsubscribed,
  d.account_cnt, d.sent_msg, d.open_msg, d.visit_msg,
  c.total_country_account_cnt, c.total_country_sent_cnt,
  c.rank_total_country_account_cnt, c.rank_total_country_sent_cnt
FROM daily_metrics AS d
JOIN ranked_country AS c USING (country)
WHERE c.rank_total_country_account_cnt <= 10 OR c.rank_total_country_sent_cnt <= 10
ORDER BY d.metric_date, d.country, d.send_interval, d.is_verified, d.is_unsubscribed;
