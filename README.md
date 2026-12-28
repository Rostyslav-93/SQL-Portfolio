# SQL Portfolio

Добірка SQL-запитів для аналізу продажів, поведінки клієнтів, маркетингу та прибутковості бізнесу.

## Аналітичні завдання

| Завдання | Основні SQL-інструменти | Код |
|---|---|---|
| Аналіз email-маркетингу | CTE, JOIN, UNION ALL, RANK | [SQL](01_email_marketing.sql) |
| Аналіз доходу за континентами | CASE WHEN, SUM OVER, JOIN | [SQL](02_revenue_by_continent.sql) |
| Динаміка продажів (MoM, YoY) | LAG, DATE_TRUNC, AVG OVER | [SQL](03_monthly_sales.sql) |
| Сегментація клієнтів | DENSE_RANK, PERCENT_RANK, DATE_DIFF | [SQL](04_customers.sql) |
| Прибутковість товарів та повернення | LEFT JOIN, SAFE_DIVIDE, PARTITION BY | [SQL](05_profitability_returns.sql) |

## Джерела даних

- Mate academy — навчальний датасет інтернет-магазину.
- Sample Superstore — роздрібні продажі у США (2014–2017).

## Ключові результати Superstore

- Виявлено 3 збиткові підкатегорії товарів.
- 19,5% клієнтів мають від'ємний сумарний прибуток.
- Частка замовлень із поверненнями становить 5,9%.
