# Карта данных

Центр анализирует открытые жалобы на финансовые организации. Единица наблюдения — жалоба, а не уникальный клиент. Оператор выбирает случай с несвоевременным ответом. Руководитель назначает исполнителя и утверждает заключение. Аналитик сравнивает продукты и каналы. Администратор отвечает за обслуживание. Внутренние проверки моделируются отдельно от результата CFPB.

Каждый справочник использует integer id (PK, обязателен, уникален, например 1) и text label (обязателен, уникален). Номера присваиваются по сортировке в пределах выгрузки. В complaints ключи справочников имеют тип integer, не уникальны и ссылаются на id. Все строки следующей таблицы открытые.

Четыре из восьми ссылок на справочники допускают NULL. Уникальность указывается в пределах таблицы. Для внешних ключей в качестве примера использована жалоба № 6706758. Примеры текста справочников показывают строку с ключом 1 каждого справочника.

|Источник|Сущность|Атрибут|Тип|Пример|Обязателен|Уникален|Категория и назначение|
|---|---|---|---|---|---|---|---|
|complaint_id|complaints|id|bigint|6706758|да|PK|открытые|
|date_received|complaints|received|date|2023-03-17|да|нет|открытые|
|date_sent_to_company|complaints|sent|date|2023-03-17|да|нет|открытые|
|timely_response|complaints|timely|boolean|true|да|нет|открытые|
|company|companies|id|integer|1|да|PK|открытые, ключ справочника|
|company|companies|label|text|007 Credit Agent|да|да|открытые|
|company|complaints|company_id|integer|1483|да|нет|открытые, FK → companies.id|
|product|products|id|integer|1|да|PK|открытые, ключ справочника|
|product|products|label|text|Bank account or service|да|да|открытые|
|product|complaints|product_id|integer|8|да|нет|открытые, FK → products.id|
|subproduct|subproducts|id|integer|1|да|PK|открытые, ключ справочника|
|subproduct|subproducts|label|text|(CD) Certificate of deposit|да|да|открытые|
|subproduct|complaints|subproduct_id|integer|16|нет|нет|открытые, FK → subproducts.id|
|issue|issues|id|integer|1|да|PK|открытые, ключ справочника|
|issue|issues|label|text|APR or interest rate|да|да|открытые|
|issue|complaints|issue_id|integer|77|да|нет|открытые, FK → issues.id|
|subissue|subissues|id|integer|1|да|PK|открытые, ключ справочника|
|subissue|subissues|label|text|Account information incorrect|да|да|открытые|
|subissue|complaints|subissue_id|integer|71|нет|нет|открытые, FK → subissues.id|
|state|states|id|integer|1|да|PK|открытые, ключ справочника|
|state|states|label|text|AA|да|да|открытые|
|state|complaints|state_id|integer|14|нет|нет|открытые, FK → states.id|
|submitted_via|channels|id|integer|1|да|PK|открытые, ключ справочника|
|submitted_via|channels|label|text|Email|да|да|открытые|
|submitted_via|complaints|channel_id|integer|6|да|нет|открытые, FK → channels.id|
|company_response_to_consumer|response_types|id|integer|1|да|PK|открытые, ключ справочника|
|company_response_to_consumer|response_types|label|text|Closed|да|да|открытые|
|company_response_to_consumer|complaints|response_id|integer|4|нет|нет|открытые, FK → response_types.id|
|тест|employees|id|int|1|да|PK|служебные|
|тест|employees|full_name|text|Иванова Анна|да|нет|учебные ПДн|
|тест|employees|login_name|text|demo_operator|да|да|учебные ПДн|
|система|complaint_reviews|id|bigint identity|6|да|PK|служебные|
|система|audit_log|id|bigint identity|6|да|PK|служебные|
|оператор|complaint_reviews|complaint_id|bigint FK|4596|да|да|служебные|
|руководитель|complaint_reviews|employee_id|int FK|1|нет|нет|служебные|
|проверка|complaint_reviews|status|text|open|да|нет|служебные|
|оператор|complaint_reviews|conclusion|text|Проверено|нет|нет|служебные|
|триггер|audit_log|changed_at|timestamptz|2026-01-01 10:00+03|да|нет|служебные|
|триггер|audit_log|actor|text|postgres/complaint_operator|да|нет|служебные|
|триггер|audit_log|entity|text|complaint_reviews|да|нет|служебные|
|триггер|audit_log|op|text|UPDATE|да|нет|служебные|
|триггер|audit_log|old_row|jsonb|{"id":1}|нет|нет|возможны ПДн|
|триггер|audit_log|new_row|jsonb|{"id":1}|нет|нет|возможны ПДн|

Bigint оставляет запас для внешних номеров и журнала. Date соответствует точности исходных дат, timestamptz различает события во времени. JSONB хранит снимки разных структур. Названия подкатегорий — самостоятельные метки, допустимые пары определяет исходное наблюдение. Отдельных зависимостей между справочниками не предполагается.

### Нормализация и границы

Одна жалоба содержит по одному значению каждого признака. Названия справочников зависят от ключа справочника, а не дублируются в обращениях. Сотрудник определяется собственным ключом. Назначение, текущий статус и заключение относятся к проверке. Для каждой таблицы с одиночным первичным ключом исключена частичная зависимость от части ключа. В рабочей модели данные о компании или сотруднике не повторяются в зависимых таблицах. Снимки JSONB в журнале и агрегаты витрины хранятся отдельно для истории и ускорения чтения.

В хранилище не переносятся zip_code, tags и company_public_response. Используется ответ клиенту company_response_to_consumer. Число дней sent − received отражает передачу в компанию. Длительность рассмотрения по этому интервалу определять нельзя.
