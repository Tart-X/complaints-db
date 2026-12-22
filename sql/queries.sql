-- Q1. Пять компаний с наибольшим числом жалоб в 2024 году
WITH top5 AS (SELECT company_id,count(*) n,count(*) FILTER(WHERE NOT timely) late FROM complaints WHERE received >= '2024-01-01' AND received < '2025-01-01' GROUP BY company_id ORDER BY n DESC,company_id LIMIT 5) SELECT label,n,late FROM top5 JOIN companies ON id=company_id ORDER BY n DESC;
-- Q2. Менее 95% своевременных ответов при 100+ наблюдениях
SELECT label,n,round(rate*100,2) pct FROM (SELECT company_id,count(*) n,avg(timely::int) rate FROM complaints GROUP BY company_id) s JOIN companies ON id=company_id WHERE n>=100 AND rate<0.95 ORDER BY rate;
-- Q3. Популярность продуктов среди телефонных обращений
SELECT p.label,count(*) n FROM complaints c JOIN products p ON p.id=product_id JOIN channels h ON h.id=channel_id WHERE h.label='Phone' GROUP BY p.label ORDER BY n DESC;
-- Q4. Разница с предыдущим представленным месяцем
WITH m AS (SELECT date_trunc('month',received) mon,count(*) n FROM complaints GROUP BY 1) SELECT mon,n,n-lag(n) OVER(ORDER BY mon) delta FROM m ORDER BY mon;
-- Q5. Ипотечные жалобы по штатам, включая неизвестный штат
SELECT s.label,count(*) n FROM complaints c JOIN products p ON p.id=product_id LEFT JOIN states s ON s.id=state_id WHERE p.label='Mortgage' GROUP BY s.label ORDER BY n DESC;
-- Q6. Три наиболее частые причины по продукту
WITH g AS (SELECT product_id,issue_id,count(*) n FROM complaints GROUP BY 1,2), r AS (SELECT *,row_number() OVER(PARTITION BY product_id ORDER BY n DESC,issue_id) pos FROM g) SELECT p.label product,i.label issue,n,pos FROM r JOIN products p ON p.id=product_id JOIN issues i ON i.id=issue_id WHERE pos<=3 ORDER BY product,pos;
-- Q7. Распределение результатов среди несвоевременных ответов
SELECT label,count(*) n,round(100.0*count(*)/sum(count(*)) OVER(),2) pct FROM complaints LEFT JOIN response_types r ON r.id=response_id WHERE NOT timely GROUP BY label ORDER BY n DESC;
-- Q8. Передача обращений за март 2023, исключая отрицательные интервалы
SELECT h.label,round(avg(sent-received),2) days_avg,min(sent-received),max(sent-received) FROM complaints c JOIN channels h ON h.id=channel_id WHERE received >= '2023-03-01' AND received < '2023-04-01' AND sent>=received GROUP BY h.label;
