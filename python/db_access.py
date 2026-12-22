"""Запуск из корня проекта. Пароль остаётся в локальном .env."""
import sys
from pathlib import Path
import pandas as pd
import psycopg
from load import prepare,cols

def script(name):
    return Path('sql',name+'.sql').read_text(encoding='utf-8')

def setup(db):
    if db.execute("SELECT to_regclass('public.complaints')").fetchone()[0]:
        print('Схема уже существует. Повторный импорт пропущен.')
        return
    prepare()
    with db.transaction():
        db.execute('CREATE EXTENSION IF NOT EXISTS pg_stat_statements')
        db.execute(script('schema'))
        for table in [*cols,'complaints']:
            print('COPY',table,flush=True)
            with open('data/'+table+'.csv','rb') as f, db.cursor() as cur:
                with cur.copy(f'COPY {table} FROM STDIN CSV') as copy:
                    while block:=f.read(262144):
                        copy.write(block)
        for file in ('logic','roles','seed','indexes'):
            db.execute(script(file))
    db.execute('VACUUM ANALYZE complaints')

def benchmark(db):
    queries=[s for s in script('queries').splitlines() if s and not s.startswith('--')]
    # Только в учебной базе. Блокировки до отката.
    with db.transaction(force_rollback=True):
        db.execute('DROP INDEX ix_received,ix_channel,ix_product,ix_late')
        for phase in ('before','after'):
            if phase=='after':
                db.execute(script('indexes'))
            for q in (1,3,5,7,8):
                for i in range(1,4):
                    plan=db.execute('EXPLAIN (ANALYZE,BUFFERS) '+queries[q-1]).fetchall()
                    Path(f'local/{phase}_Q{q}_{i}.txt').write_text('\n'.join(x[0] for x in plan),encoding='utf-8')
                    print(phase,q,i,plan[-1][0])

def main(db,cmd):
    Path('local').mkdir(exist_ok=True)
    if cmd=='setup':
        setup(db)
        cmd='quality'
    if cmd=='quality':
        print('rows, duplicates, missing keys, state NULL, subissue NULL, sent earlier, late')
        print(db.execute('''SELECT count(*),count(*)-count(distinct id),count(*)-count(company_id),
        count(*)-count(state_id),count(*)-count(subissue_id),count(*) filter(where sent<received),
        count(*) filter(where not timely) FROM complaints''').fetchone())
        print(db.execute('SELECT count(*),sum(total) FROM mv_statistics').fetchone())
    elif cmd=='find':
        print(db.execute('SELECT * FROM v_complaints WHERE id=%s',(int(sys.argv[2]),)).fetchone())
    elif cmd=='history':
        print(db.execute("SELECT * FROM v_history WHERE coalesce(new_row,old_row)->>'id'=%s ORDER BY id",(sys.argv[2],)).fetchall())
    elif cmd=='export':
        db.execute('REFRESH MATERIALIZED VIEW mv_statistics')
        cur=db.execute('SELECT * FROM mv_statistics ORDER BY total DESC')
        pd.DataFrame(cur.fetchall(),columns=[c.name for c in cur.description]).to_csv('local/statistics.csv',index=False,encoding='utf-8-sig')
    elif cmd=='rollback':
        try:
            with db.transaction():
                db.execute('SET LOCAL ROLE complaint_supervisor')
                db.execute('UPDATE complaint_reviews SET employee_id=NULL WHERE id=6')
                db.execute("UPDATE complaint_reviews SET status='closed' WHERE id=6")
        except psycopg.errors.RaiseException as exc:
            print('Откат:',exc)
            print(db.execute('SELECT * FROM complaint_reviews WHERE id=6').fetchone())
    elif cmd=='bench':
        benchmark(db)
    else:
        raise SystemExit('setup | quality | find ID | history ID | export | rollback | bench')

if __name__=='__main__':
    password=Path('.env').read_text().strip().split('=',1)[1]
    with psycopg.connect(host='127.0.0.1',port=55436,user='postgres',dbname='complaints',password=password,autocommit=True) as db:
        main(db,sys.argv[1])
