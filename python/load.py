from pathlib import Path
import pandas as pd
import pyarrow.parquet as pq
import urllib.request, hashlib

cols={'companies':'company','products':'product','subproducts':'subproduct','issues':'issue','subissues':'subissue','states':'state','channels':'submitted_via','response_types':'company_response_to_consumer'}
def prepare():
    f=Path('raw.parquet')
    if not f.exists():
        try:
            urllib.request.urlretrieve('https://huggingface.co/datasets/DNielen/cfpb-consumer-complaints/resolve/da41319d85ad585f96451407830de3cc4622fd09/complaints_zstd.parquet', 'download.tmp')
        except OSError:
            urllib.request.urlretrieve('https://huggingface.co/datasets/DNielen/cfpb-consumer-complaints/resolve/main/complaints_zstd.parquet','download.tmp')
        Path('download.tmp').replace(f)
    if hashlib.sha256(f.read_bytes()).hexdigest()!='8a2743576e204e9a0f7f7a341ae02e9503cfa79a950d35e67d3d48efb968f9c4':
        raise ValueError('Проверьте версию raw.parquet')
    frame=pd.concat([b.take(list(range(0,len(b),12))).to_pandas() for b in pq.ParquetFile(f).iter_batches(240000,columns=list(cols.values())+['complaint_id','date_received','date_sent_to_company','timely_response'])],ignore_index=True).iloc[:1500000].copy()
    print(frame.isna().sum(),frame.complaint_id.duplicated().sum(),frame.date_received.min(),frame.date_received.max())
    out=frame[['complaint_id','date_received','date_sent_to_company','timely_response']].copy()
    Path('data').mkdir(exist_ok=True)
    for name,key in cols.items():
        codes,labels=pd.factorize(frame[key],sort=True)
        pd.Series(labels,index=range(1,len(labels)+1)).to_csv('data/'+name+'.csv',header=False)
        out[name+'_id']=pd.array(codes+1,dtype='Int32')
        out.loc[codes<0,name+'_id']=pd.NA
    out.to_csv('data/complaints.csv',index=False,header=False)
if __name__=='__main__': prepare()
