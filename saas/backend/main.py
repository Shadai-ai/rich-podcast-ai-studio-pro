import os, uuid, json, hashlib
from datetime import datetime,timezone
from contextlib import asynccontextmanager
from typing import Literal
import jwt,boto3
from botocore.config import Config
from fastapi import FastAPI,Depends,HTTPException,Request
from fastapi.responses import Response
from pydantic import BaseModel,Field,ConfigDict
from sqlalchemy import create_engine, text
from core import can,episode_errors,render_feed,https_url

DATABASE_URL=os.getenv('DATABASE_URL','sqlite:///./rich.db')
engine=create_engine(DATABASE_URL,**({'connect_args':{'check_same_thread':False}} if DATABASE_URL.startswith('sqlite') else {}))
# Schema initialization is an explicit CLI operation, never a request side effect.
def init_db():
 from sqlalchemy import MetaData,Table,Column,String,Text,Integer
 m=MetaData()
 Table('members',m,Column('tenant',String,primary_key=True),Column('subject',String,primary_key=True),Column('role',String,nullable=False))
 for name in ['projects','episodes','assets']:
  Table(name,m,Column('id',String,primary_key=True),Column('tenant',String,nullable=False,index=True),Column('parent',String,index=True),Column('data',Text,nullable=False),Column('version',Integer,nullable=False,default=1))
 Table('audit',m,Column('id',String,primary_key=True),Column('tenant',String),Column('subject',String),Column('action',String),Column('target',String),Column('at',String))
 m.create_all(engine)

app=FastAPI(title='Rich Podcast AI Studio PRO',version='0.1.0')
class Strict(BaseModel): model_config=ConfigDict(extra='forbid',str_strip_whitespace=True)
class Project(Strict):
 title:str=Field(min_length=1,max_length=250)
 description:str=Field(min_length=1,max_length=10000)
 website:str
 artwork:str
 author:str=''
 language:str='ar-AE'
 category:Literal['Arts','Business','Comedy','Education','Fiction','Government','History','Health & Fitness','Kids & Family','Leisure','Music','News','Religion & Spirituality','Science','Society & Culture','Sports','Technology','True Crime','TV & Film']='Education'
 explicit:bool=False
class Episode(Strict):
 title:str=Field(min_length=1,max_length=250)
 description:str=Field(min_length=1,max_length=30000)
 script:str=Field(default='',max_length=100000)
 asset_id:str|None=None
 consent:bool=False
 rights:bool=False
 explicit:bool=False
class Revision(Strict): version:int
class Publish(Revision): at:datetime|None=None
class Upload(Strict):
 filename:str=Field(min_length=1,max_length=255)
 mime:Literal['audio/mpeg','audio/mp4']
 bytes:int=Field(gt=0,le=524288000)
class Complete(Strict): checksum_sha256:str=Field(pattern=r'^[a-f0-9]{64}$')

async def actor(req:Request):
 token=req.headers.get('authorization','').removeprefix('Bearer ')
 tenant=req.headers.get('x-tenant-id','')
 try:
  jwks=os.environ['OIDC_JWKS_URL'];issuer=os.environ['OIDC_ISSUER'];aud=os.environ['OIDC_AUDIENCE']
  key=jwt.PyJWKClient(jwks).get_signing_key_from_jwt(token).key
  claims=jwt.decode(token,key,algorithms=['RS256'],audience=aud,issuer=issuer,options={'require':['exp','sub','iss','aud']})
 except Exception: raise HTTPException(401,'Valid platform OIDC access token required')
 with engine.connect() as c:
  role=c.execute(text('SELECT role FROM members WHERE tenant=:t AND subject=:s'),{'t':tenant,'s':claims['sub']}).scalar()
 if not role: raise HTTPException(403,'Tenant membership required')
 return {'tenant':tenant,'sub':claims['sub'],'role':role}
def require(a,act):
 if not can(a['role'],act): raise HTTPException(403,'Permission denied')
def audit(c,a,action,target):
 c.execute(text('INSERT INTO audit VALUES (:id,:t,:s,:a,:target,:at)'),{'id':str(uuid.uuid4()),'t':a['tenant'],'s':a['sub'],'a':action,'target':target,'at':datetime.now(timezone.utc).isoformat()})
def get(c,table,id,a):
 r=c.execute(text(f'SELECT * FROM {table} WHERE id=:id AND tenant=:t'),{'id':id,'t':a['tenant']}).mappings().first()
 if not r: raise HTTPException(404,'Not found')
 return {**json.loads(r['data']),'id':r['id'],'version':r['version'],'parent':r['parent']}
def save(c,table,id,a,data,parent=None,version=None):
 d={k:v for k,v in data.items() if k not in ('id','version','parent')}
 values={'id':id,'t':a['tenant'],'p':parent,'d':json.dumps(d),'v':version}
 if version is None:
  c.execute(text(f'INSERT INTO {table}(id,tenant,parent,data,version) VALUES (:id,:t,:p,:d,1)'),values)
 else:
  r=c.execute(text(f'UPDATE {table} SET data=:d,version=version+1 WHERE id=:id AND tenant=:t AND version=:v'),values)
  if r.rowcount!=1: raise HTTPException(409,'Revision conflict; reload before retrying')
 audit(c,a,table+'.save',id)
 return get(c,table,id,a)
def storage():
 needed=['S3_ENDPOINT','S3_BUCKET','AWS_ACCESS_KEY_ID','AWS_SECRET_ACCESS_KEY','MEDIA_ORIGIN']
 if not all(os.getenv(k) for k in needed): raise HTTPException(503,'Object storage is not configured')
 return boto3.client('s3',endpoint_url=os.environ['S3_ENDPOINT'],region_name=os.getenv('AWS_REGION','us-east-1'),config=Config(signature_version='s3v4'))
@app.get('/health')
def health(): return {'status':'ok','release':'0.1.0','commercial_ready':False}
@app.get('/v1/capabilities')
def capabilities(): return {'core':'implemented; deployment required','billing':'not connected','ai':'model-assisted drafting in plugin; API generation not connected','analytics':'workflow counts only; no listener measurement','distribution':'RSS only; no directory API connected'}
@app.get('/v1/projects')
def projects(a=Depends(actor)):
 require(a,'read')
 with engine.connect() as c:
  return [get(c,'projects',r,a) for r in c.execute(text('SELECT id FROM projects WHERE tenant=:t'),{'t':a['tenant']}).scalars()]
@app.post('/v1/projects',status_code=201)
def create_project(body:Project,a=Depends(actor)):
 require(a,'write')
 if not https_url(body.website) or not https_url(body.artwork): raise HTTPException(422,'HTTPS website/artwork required')
 with engine.begin() as c: return save(c,'projects',str(uuid.uuid4()),a,body.model_dump())
@app.get('/v1/projects/{id}/episodes')
def episodes(id:str,a=Depends(actor)):
 require(a,'read')
 with engine.connect() as c:
  get(c,'projects',id,a)
  return [get(c,'episodes',r,a) for r in c.execute(text('SELECT id FROM episodes WHERE tenant=:t AND parent=:p'),{'t':a['tenant'],'p':id}).scalars()]
@app.post('/v1/projects/{id}/episodes',status_code=201)
def create_episode(id:str,body:Episode,a=Depends(actor)):
 require(a,'write')
 with engine.begin() as c:
  get(c,'projects',id,a)
  if body.asset_id:
   asset=get(c,'assets',body.asset_id,a)
   if asset['parent']!=id or asset['state']!='verified': raise HTTPException(422,'Verified asset in this project required')
  return save(c,'episodes',str(uuid.uuid4()),a,{**body.model_dump(),'status':'draft','guid':'urn:uuid:'+str(uuid.uuid4())},id)
@app.put('/v1/episodes/{id}')
def edit_episode(id:str,body:Episode,version:int,a=Depends(actor)):
 require(a,'write')
 with engine.begin() as c:
  e=get(c,'episodes',id,a)
  # Editing any approved revision invalidates approval. Published media is immutable.
  if e['status'] in ('published','scheduled'): raise HTTPException(409,'Unpublish before editing')
  return save(c,'episodes',id,a,{**e,**body.model_dump(),'status':'draft'},version=version)
def ready(c,e,a):
 if not e.get('asset_id'): raise HTTPException(422,'Verified media required')
 asset=get(c,'assets',e['asset_id'],a)
 if asset['parent']!=e['parent'] or asset['state']!='verified': raise HTTPException(422,'Verified project media required')
 e.update(media_url=asset['url'],length=asset['bytes'],mime=asset['mime'])
 errors=episode_errors(e)
 if errors: raise HTTPException(422,errors)
 return e
@app.post('/v1/episodes/{id}/approve')
def approve(id:str,body:Revision,a=Depends(actor)):
 require(a,'approve')
 with engine.begin() as c:
  e=ready(c,get(c,'episodes',id,a),a)
  if e['status']!='draft': raise HTTPException(409,'Only draft revisions can be approved')
  e.update(status='approved',approved_by=a['sub']);return save(c,'episodes',id,a,e,version=body.version)
@app.post('/v1/episodes/{id}/publish')
def publish(id:str,body:Publish,a=Depends(actor)):
 require(a,'publish')
 when=body.at or datetime.now(timezone.utc)
 if when.tzinfo is None: raise HTTPException(422,'Timezone required')
 with engine.begin() as c:
  e=ready(c,get(c,'episodes',id,a),a)
  if e['status']!='approved': raise HTTPException(409,'Approval of current revision required')
  # Scheduled feed visibility is computed at request time. No pretend worker execution.
  e.update(status='published',published_at=when.isoformat())
  return save(c,'episodes',id,a,e,version=body.version)
@app.post('/v1/episodes/{id}/unpublish')
def unpublish(id:str,body:Revision,a=Depends(actor)):
 require(a,'publish')
 with engine.begin() as c:
  e=get(c,'episodes',id,a);e['status']='draft';return save(c,'episodes',id,a,e,version=body.version)
@app.post('/v1/projects/{id}/uploads',status_code=201)
def upload(id:str,body:Upload,a=Depends(actor)):
 require(a,'write');s3=storage();asset=str(uuid.uuid4());key=f"{a['tenant']}/{id}/{asset}"
 with engine.begin() as c:
  get(c,'projects',id,a)
  record=save(c,'assets',asset,a,{**body.model_dump(),'key':key,'state':'pending'},id)
 # Presigned POST policy enforces exact size and MIME. Object remains private quarantine until verified.
 policy=s3.generate_presigned_post(os.environ['S3_BUCKET'],key,Fields={'Content-Type':body.mime},Conditions=[{'Content-Type':body.mime},['content-length-range',body.bytes,body.bytes]],ExpiresIn=300)
 return {'asset':record,'upload':policy,'expires_in':300}
@app.post('/v1/assets/{id}/complete')
def complete(id:str,body:Complete,a=Depends(actor)):
 require(a,'write');s3=storage()
 with engine.begin() as c:
  r=get(c,'assets',id,a)
  # Completion intentionally fails closed: file sniffing/virus scan worker must attest before verification.
  head=s3.head_object(Bucket=os.environ['S3_BUCKET'],Key=r['key'])
  if head['ContentLength']!=r['bytes'] or head.get('ContentType')!=r['mime']: raise HTTPException(422,'Upload metadata mismatch')
  r.update(state='awaiting_scan',claimed_checksum=body.checksum_sha256)
  return save(c,'assets',id,a,r,version=r['version'])
@app.get('/feeds/{id}.xml')
def feed(id:str,req:Request):
 # Public in standalone deployment. Projects are public-feed by explicit creation in MVP.
 with engine.connect() as c:
  row=c.execute(text('SELECT tenant FROM projects WHERE id=:id'),{'id':id}).first()
  if not row: raise HTTPException(404)
  a={'tenant':row[0]};show=get(c,'projects',id,a)
  items=[get(c,'episodes',r,a) for r in c.execute(text('SELECT id FROM episodes WHERE parent=:id AND tenant=:t'),{'id':id,'t':row[0]}).scalars()]
 origin=os.environ.get('PUBLIC_ORIGIN','')
 if not https_url(origin): raise HTTPException(503,'PUBLIC_ORIGIN HTTPS configuration required')
 try: xml=render_feed(show,items,origin+'/feeds/'+id+'.xml')
 except ValueError as ex: raise HTTPException(422,str(ex))
 etag='"'+hashlib.sha256(xml).hexdigest()+'"'
 if req.headers.get('if-none-match')==etag: return Response(status_code=304,headers={'ETag':etag})
 return Response(xml,media_type='application/rss+xml',headers={'ETag':etag,'Cache-Control':'public, max-age=60'})
@app.get('/v1/projects/{id}/analytics')
def analytics(id:str,a=Depends(actor)):
 items=episodes(id,a);now=datetime.now(timezone.utc)
 return {'episodes':len(items),'feed_visible':sum(e['status']=='published' and datetime.fromisoformat(e['published_at'])<=now for e in items),'downloads':None,'plays':None,'streams':None,'reach':None,'unique_listeners':None,'note':'Workflow counts only. Listener telemetry is not connected.'}
@app.get('/v1/export')
def export(a=Depends(actor)):
 require(a,'read')
 with engine.connect() as c:
  return {table:[get(c,table,r,a) for r in c.execute(text(f'SELECT id FROM {table} WHERE tenant=:t'),{'t':a['tenant']}).scalars()] for table in ('projects','episodes','assets')}
if __name__=='__main__': init_db()
