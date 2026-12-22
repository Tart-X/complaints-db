-- Запускать от postgres или владельца витрины complaint_admin.
REFRESH MATERIALIZED VIEW public.mv_statistics;

-- Аналитик видит итоговую статистику. Более точный процент помогает
-- различить полное соблюдение сроков и округление до 100,00%.
BEGIN;
SET LOCAL ROLE complaint_analyst;
SELECT company, total, on_time, late, pct,
       round(100.0 * on_time / NULLIF(total, 0), 5) AS pct_precise, level
FROM public.mv_statistics
WHERE pct = 100 AND late > 0
ORDER BY total DESC;

SELECT level, count(*) AS companies, sum(total) AS complaints, sum(late) AS late
FROM public.mv_statistics
GROUP BY level
ORDER BY companies DESC;
ROLLBACK;
