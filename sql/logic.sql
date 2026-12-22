CREATE VIEW v_complaints AS
SELECT c.id,c.received,c.sent,c.timely,b.label company,p.label product,i.label issue,r.label outcome
FROM complaints c JOIN companies b ON b.id=company_id JOIN products p ON p.id=product_id JOIN issues i ON i.id=issue_id LEFT JOIN response_types r ON r.id=response_id;

CREATE FUNCTION grade(n bigint,good bigint) RETURNS text LANGUAGE sql IMMUTABLE AS $$
 SELECT CASE WHEN n<100 THEN 'Недостаточно данных' WHEN good>=n*0.99 THEN 'Высокий' WHEN good>=n*0.95 THEN 'Средний' ELSE 'Низкий' END $$;
CREATE FUNCTION compliance(company_key int,d1 date,d2 date) RETURNS text LANGUAGE plpgsql STABLE AS $$
BEGIN
 IF d2<d1 THEN RAISE EXCEPTION 'Проверьте границы периода'; END IF;
 RETURN (SELECT grade(count(*),count(*) FILTER(WHERE timely)) FROM complaints WHERE company_id=company_key AND received BETWEEN d1 AND d2);
END $$;
CREATE MATERIALIZED VIEW mv_statistics AS
SELECT company,count(*) total,count(*) FILTER(WHERE timely) on_time,count(*) FILTER(WHERE NOT timely) late,
round(100*avg(timely::int),2) pct,grade(count(*),count(*) FILTER(WHERE timely)) level,
count(*) FILTER(WHERE outcome='Closed with monetary relief') monetary,
count(*) FILTER(WHERE outcome='Closed with non-monetary relief') non_monetary
FROM v_complaints GROUP BY company;
CREATE FUNCTION check_review() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NOT EXISTS(SELECT FROM public.complaints WHERE id=NEW.complaint_id AND NOT timely) THEN RAISE EXCEPTION 'Для проверки нужна жалоба с несвоевременным ответом'; END IF;
 IF TG_OP='UPDATE' AND OLD.status='closed' THEN RAISE EXCEPTION 'Проверка уже закрыта'; END IF;
 IF NEW.status='closed' AND (NEW.employee_id IS NULL OR coalesce(NEW.conclusion,'') !~ '[^[:space:]]') THEN RAISE EXCEPTION 'Нужны ответственный и заключение'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER validate_review BEFORE INSERT OR UPDATE ON complaint_reviews FOR EACH ROW EXECUTE FUNCTION check_review();
CREATE FUNCTION record_change() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 INSERT INTO public.audit_log(actor,entity,op,old_row,new_row) VALUES(session_user||'/'||current_setting('role'),TG_TABLE_NAME,TG_OP,to_jsonb(OLD),to_jsonb(NEW));
 RETURN NULL;
END $$;
CREATE TRIGGER log_reviews AFTER INSERT OR UPDATE OR DELETE ON complaint_reviews FOR EACH ROW EXECUTE FUNCTION record_change();
CREATE TRIGGER log_staff AFTER INSERT OR UPDATE OR DELETE ON employees FOR EACH ROW EXECUTE FUNCTION record_change();
CREATE VIEW v_history AS SELECT id,changed_at,actor,op,old_row,new_row FROM audit_log WHERE entity='complaint_reviews';
