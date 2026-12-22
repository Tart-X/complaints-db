CREATE INDEX ix_received ON complaints(received) INCLUDE(company_id,timely,sent,channel_id);
CREATE INDEX ix_channel ON complaints(channel_id,product_id);
CREATE INDEX ix_product ON complaints(product_id,state_id);
CREATE INDEX ix_late ON complaints(response_id) WHERE NOT timely;
