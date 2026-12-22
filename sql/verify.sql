-- Проверка на исходном снимке после setup. Запускать от postgres как один сценарий.
-- Строки не сохраняются. Номера identity могут продвинуться.
BEGIN;
DO $test$
BEGIN
 IF (SELECT count(*) FROM complaints) <> 1500000
    OR (SELECT count(*) FROM v_complaints) <> 1500000
    OR (SELECT count(*) FROM mv_statistics) <> 4369
    OR (SELECT sum(total) FROM mv_statistics) IS DISTINCT FROM 1500000
    OR (SELECT sum(late) FROM mv_statistics) IS DISTINCT FROM 9041
    OR (SELECT count(*) FROM complaints WHERE NOT timely) <> 9041
    OR (SELECT count(*) FROM complaints WHERE response_id IS NULL) <> 2
    OR (SELECT count(*) FROM complaints WHERE received > sent) <> 598
 THEN RAISE EXCEPTION 'Объём или профиль данных расходится с контрольным снимком'; END IF;
 IF grade(99,99) <> 'Недостаточно данных' OR grade(100,94) <> 'Низкий'
    OR grade(100,95) <> 'Средний' OR grade(100,99) <> 'Высокий'
    OR compliance(1483,'2011-12-01','2026-11-14') IS DISTINCT FROM 'Высокий'
 THEN RAISE EXCEPTION 'Ошибка классификации'; END IF;
 BEGIN
   PERFORM compliance(1483,'2025-01-02','2025-01-01');
   RAISE EXCEPTION 'Принят обратный период' USING ERRCODE='23514';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM <> 'Проверьте границы периода' THEN RAISE; END IF;
 END;
END $test$;

SET LOCAL ROLE complaint_operator;
DO $test$
BEGIN
 BEGIN
   INSERT INTO complaint_reviews(complaint_id) VALUES (6706758);
   RAISE EXCEPTION 'Принята своевременная жалоба' USING ERRCODE='23514';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM <> 'Для проверки нужна жалоба с несвоевременным ответом' THEN RAISE; END IF;
 END;
 BEGIN
   UPDATE complaint_reviews SET status='closed' WHERE id=6;
   RAISE EXCEPTION 'Оператор изменил статус';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 BEGIN
   UPDATE complaint_reviews SET conclusion='test' WHERE id=1;
   RAISE EXCEPTION 'Изменена закрытая проверка' USING ERRCODE='23514';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM <> 'Проверка уже закрыта' THEN RAISE; END IF;
 END;
 UPDATE complaint_reviews SET conclusion='   ' WHERE id=6;
 IF NOT FOUND THEN RAISE EXCEPTION 'Отсутствует проверка 6'; END IF;
END $test$;

SET LOCAL ROLE complaint_supervisor;
DO $test$
BEGIN
 BEGIN
   UPDATE complaint_reviews SET status='closed' WHERE id=6;
   RAISE EXCEPTION 'Принято пустое заключение' USING ERRCODE='23514';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM <> 'Нужны ответственный и заключение' THEN RAISE; END IF;
 END;
END $test$;

SET LOCAL ROLE complaint_operator;
UPDATE complaint_reviews SET conclusion='QA-6' WHERE id=6;
SET LOCAL ROLE complaint_supervisor;
DO $test$
BEGIN
 UPDATE complaint_reviews SET status='closed' WHERE id=6;
 IF NOT EXISTS (SELECT FROM v_history WHERE new_row->>'id'='6'
    AND new_row->>'conclusion'='QA-6' AND old_row->>'status'='open'
    AND new_row->>'status'='closed' AND actor LIKE '%/complaint_supervisor')
 THEN RAISE EXCEPTION 'Аудит закрытия отсутствует'; END IF;
END $test$;

SET LOCAL ROLE complaint_analyst;
DO $test$
BEGIN
 PERFORM 1 FROM v_complaints LIMIT 1;
 PERFORM 1 FROM mv_statistics LIMIT 1;
 BEGIN
   PERFORM 1 FROM employees;
   RAISE EXCEPTION 'Открыты сотрудники';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 BEGIN
   PERFORM 1 FROM audit_log;
   RAISE EXCEPTION 'Открыт аудит';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $test$;

SET LOCAL ROLE complaint_admin;
INSERT INTO employees VALUES (-100,'Тест аудита','qa_delete');
DELETE FROM employees WHERE id=-100;
DO $test$
BEGIN
 IF NOT EXISTS (SELECT FROM audit_log WHERE entity='employees' AND op='DELETE'
     AND old_row->>'login_name'='qa_delete' AND new_row IS NULL)
 THEN RAISE EXCEPTION 'Нет снимка удалённой записи'; END IF;
END $test$;
ROLLBACK;

DO $test$
BEGIN
 IF NOT EXISTS (SELECT FROM complaint_reviews WHERE id=6 AND status='open' AND conclusion IS NULL)
    OR EXISTS (SELECT FROM audit_log WHERE new_row->>'conclusion'='QA-6')
 THEN RAISE EXCEPTION 'Не прошла проверка отката'; END IF;
END $test$;
SELECT 'OK' AS verification;
