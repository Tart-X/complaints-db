-- Вариант Q1 за последний полный календарный год относительно снимка CFPB.
-- Для максимальной даты 14.11.2026 отчётный период — 2025 год.
-- Владелец БД или complaint_admin, без доступа к сотрудникам в результирующем наборе.
WITH bounds AS (
    SELECT date_trunc('year', max(received)::timestamp)::date AS end_exclusive
    FROM public.complaints
), leaders AS (
    SELECT c.company_id,
           extract(year FROM b.end_exclusive)::int - 1 AS report_year,
           count(*) AS total,
           count(*) FILTER (WHERE NOT c.timely) AS late
    FROM public.complaints AS c
    CROSS JOIN bounds AS b
    WHERE c.received >= (b.end_exclusive - interval '1 year')::date
      AND c.received < b.end_exclusive
    GROUP BY c.company_id, b.end_exclusive
    ORDER BY total DESC, c.company_id
    LIMIT 5
)
SELECT l.report_year, d.label AS company, l.total, l.late
FROM leaders AS l
JOIN public.companies AS d ON d.id = l.company_id
ORDER BY l.total DESC, l.company_id;
