"""Trusted operator worker CLI. Deploy only in a sandbox with ClamAV + FFprobe.
No caller may choose local file paths or object keys. No user-facing endpoint.
Requires separate public bucket and storage permissions. No queue runtime included.
"""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
from urllib.parse import quote
from sqlalchemy import text
from main import engine,get,save,storage

def verify_download(stream,path,expected_size,expected_hash):
 h=hashlib.sha256();size=0
 with open(path,'wb') as f:
  while True:
   b=stream.read(1024*1024)
   if not b: break
   size+=len(b)
   if size>expected_size: raise ValueError('Object exceeds declared size')
   h.update(b);f.write(b)
 if size!=expected_size or h.hexdigest()!=expected_hash: raise ValueError('Object checksum or size mismatch')
 return h.hexdigest()

def run(tenant,asset_id):
 a={'tenant':tenant,'sub':'trusted-scan-worker','role':'owner'}
 with engine.connect() as c: r=get(c,'assets',asset_id,a)
 if r['state']!='awaiting_scan': raise ValueError('Asset must be awaiting_scan')
 origin=os.environ['MEDIA_ORIGIN'].rstrip('/');bucket=os.environ['S3_PUBLIC_BUCKET']
 if not origin.startswith('https://'): raise ValueError('HTTPS media origin required')
 s3=storage();obj=s3.get_object(Bucket=os.environ['S3_BUCKET'],Key=r['key'])
 with tempfile.TemporaryDirectory() as tmp:
  path=Path(tmp)/('input.mp3' if r['mime']=='audio/mpeg' else 'input.m4a')
  try: checksum=verify_download(obj['Body'],path,r['bytes'],r['claimed_checksum'])
  finally: obj['Body'].close()
  # ClamAV must be installed and signatures kept up to date by operations.
  subprocess.run(['clamscan','--no-summary',str(path)],check=True,timeout=300,capture_output=True)
  probe=subprocess.run(['ffprobe','-v','error','-protocol_whitelist','file','-show_format','-show_streams','-of','json',str(path)],check=True,timeout=60,capture_output=True)
  info=json.loads(probe.stdout);formats=info.get('format',{}).get('format_name','').split(',');audio=[s for s in info.get('streams',[]) if s.get('codec_type')=='audio']
  if not audio or float(info['format'].get('duration',0))<=0: raise ValueError('Usable audio stream required')
  if r['mime']=='audio/mpeg' and ('mp3' not in formats or audio[0].get('codec_name')!='mp3'): raise ValueError('Expected MP3')
  if r['mime']=='audio/mp4' and not {'mov','mp4','m4a'}.intersection(formats): raise ValueError('Expected MP4/M4A')
  key=r['key']+'/'+checksum+('.mp3' if r['mime']=='audio/mpeg' else '.m4a')
  # Promote verified local bytes, never re-copy a potentially overwritten quarantine object.
  with open(path,'rb') as f: s3.put_object(Bucket=bucket,Key=key,Body=f,ContentType=r['mime'],ContentLength=r['bytes'],CacheControl='public,max-age=31536000,immutable')
  # Public-bucket IAM must prohibit mutable publication keys from end users.
  with engine.begin() as c:
   latest=get(c,'assets',asset_id,a)
   if latest['version']!=r['version'] or latest['state']!='awaiting_scan': raise ValueError('Asset changed while scanning; orphan object needs cleanup')
   latest.update(state='verified',sha256=checksum,url=origin+'/'+quote(key,safe='/'),duration=float(info['format']['duration']))
   save(c,'assets',asset_id,a,latest,version=latest['version'])
 return {'asset_id':asset_id,'state':'verified','sha256':checksum}
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('tenant');p.add_argument('asset_id');a=p.parse_args();print(json.dumps(run(a.tenant,a.asset_id)))
