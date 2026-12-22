INSERT INTO employees VALUES(1,'Иванова Анна','demo_operator'),(2,'Петров Илья','demo_backup');
INSERT INTO complaint_reviews(complaint_id,employee_id) SELECT id,1 FROM complaints WHERE NOT timely ORDER BY id LIMIT 20;
UPDATE complaint_reviews SET conclusion='Учебная проверка. Нарушение срока отмечено.',status='closed' WHERE id<=5;
