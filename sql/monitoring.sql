SELECT relname,seq_scan,idx_scan,pg_total_relation_size(relid) bytes FROM pg_stat_user_tables ORDER BY bytes DESC;
SELECT indexrelname,idx_scan,pg_relation_size(indexrelid) bytes FROM pg_stat_user_indexes ORDER BY idx_scan DESC;
SELECT calls,total_exec_time,mean_exec_time,left(query,120) FROM pg_stat_statements WHERE dbid=(SELECT oid FROM pg_database WHERE datname=current_database()) ORDER BY calls DESC LIMIT 10;
SELECT calls,total_exec_time,left(query,120) FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;
