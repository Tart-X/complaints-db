CREATE TABLE companies(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE products(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE subproducts(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE issues(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE subissues(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE states(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE channels(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE response_types(id integer PRIMARY KEY, label text NOT NULL UNIQUE);
CREATE TABLE complaints(id bigint PRIMARY KEY, received date NOT NULL, sent date NOT NULL, timely boolean NOT NULL,
 company_id int NOT NULL REFERENCES companies, product_id int NOT NULL REFERENCES products, subproduct_id int REFERENCES subproducts,
 issue_id int NOT NULL REFERENCES issues, subissue_id int REFERENCES subissues, state_id int REFERENCES states, channel_id int NOT NULL REFERENCES channels, response_id int REFERENCES response_types);
CREATE TABLE employees(id int PRIMARY KEY, full_name text NOT NULL, login_name text NOT NULL UNIQUE);
CREATE TABLE complaint_reviews(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, complaint_id bigint NOT NULL UNIQUE REFERENCES complaints, employee_id int REFERENCES employees, status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','closed')), conclusion text);
CREATE TABLE audit_log(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, changed_at timestamptz DEFAULT clock_timestamp() NOT NULL, actor text NOT NULL, entity text NOT NULL, op text NOT NULL, old_row jsonb, new_row jsonb);
