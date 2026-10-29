import os,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
_temp=tempfile.TemporaryDirectory();os.environ['DATABASE_URL']='sqlite:///'+_temp.name+'/test.db';os.environ['PUBLIC_ORIGIN']='https://pod.example.com'
import main
from fastapi.testclient import TestClient
from sqlalchemy import text
import pytest
main.init_db();client=TestClient(main.app)
def identity(tenant='one',role='owner'):
 main.app.dependency_overrides[main.actor]=lambda:{'tenant':tenant,'sub':'test','role':role}
def project():
 identity();return client.post('/v1/projects',json={'title':'تجربة','description':'بودكاست','website':'https://example.com','artwork':'https://example.com/a.jpg'}).json()
def ep(p): return client.post('/v1/projects/'+p['id']+'/episodes',json={'title':'حلقة','description':'اختبار','consent':True,'rights':True}).json()
def test_auth_fail_closed():
 main.app.dependency_overrides.clear();assert client.get('/v1/projects').status_code==401

def test_isolation_and_roles():
 p=project();identity('two');assert client.get('/v1/projects').json()==[];assert client.get('/v1/projects/'+p['id']+'/episodes').status_code==404
 identity(role='analyst');assert client.post('/v1/projects',json={'title':'x','description':'x','website':'https://e.com','artwork':'https://e.com/i'}).status_code==403

def test_missing_media_and_stale_edit():
 p=project();e=ep(p);assert client.post('/v1/episodes/'+e['id']+'/approve',json={'version':1}).status_code==422
 body={'title':'تعديل','description':'وصف','consent':True,'rights':True}
 r=client.put('/v1/episodes/'+e['id']+'?version=1',json=body);assert r.status_code==200;assert r.json()['guid']==e['guid']
 assert client.put('/v1/episodes/'+e['id']+'?version=1',json=body).status_code==409

def test_publish_requires_exact_approval_and_preserves_guid():
 p=project();e=ep(p);identity();a={'tenant':'one','sub':'worker','role':'owner'}
 # Test fixture represents trusted scanner; no public endpoint can create verified assets.
 with main.engine.begin() as c:
  asset=main.save(c,'assets','asset-'+e['id'],a,{'state':'verified','url':'https://media.example.com/'+e['id']+'.mp3','bytes':100,'mime':'audio/mpeg'},p['id'])
 body={'title':'حلقة','description':'وصف','asset_id':asset['id'],'consent':True,'rights':True}
 e=client.put('/v1/episodes/'+e['id']+'?version=1',json=body).json()
 assert client.post('/v1/episodes/'+e['id']+'/publish',json={'version':2}).status_code==409
 approved=client.post('/v1/episodes/'+e['id']+'/approve',json={'version':2});assert approved.status_code==200
 assert client.post('/v1/episodes/'+e['id']+'/publish',json={'version':2}).status_code==409
 r=client.post('/v1/episodes/'+e['id']+'/publish',json={'version':3,'at':'2030-01-01T00:00:00Z'});assert r.status_code==200
 f=client.get('/feeds/'+p['id']+'.xml');assert f.status_code==200;assert '<item>' not in f.text
 assert client.get('/feeds/'+p['id']+'.xml',headers={'If-None-Match':f.headers['etag']}).status_code==304
 assert client.put('/v1/episodes/'+e['id']+'?version=4',json=body).status_code==409
 m=client.get('/v1/projects/'+p['id']+'/analytics').json();assert m['downloads'] is None

def test_edit_invalidates_approval():
 p=project();e=ep(p);a={'tenant':'one','sub':'worker','role':'owner'}
 with main.engine.begin() as c:
  main.save(c,'assets','a-'+e['id'],a,{'state':'verified','url':'https://media.example.com/'+e['id'],'bytes':10,'mime':'audio/mpeg'},p['id'])
 b={'title':'x','description':'y','asset_id':'a-'+e['id'],'rights':True,'consent':True}
 client.put('/v1/episodes/'+e['id']+'?version=1',json=b);client.post('/v1/episodes/'+e['id']+'/approve',json={'version':2})
 assert client.put('/v1/episodes/'+e['id']+'?version=3',json=b).json()['status']=='draft'
 assert client.post('/v1/episodes/'+e['id']+'/publish',json={'version':4}).status_code==409

def test_real_signature_issuer_audience_and_membership(monkeypatch):
 from cryptography.hazmat.primitives.asymmetric import rsa
 from types import SimpleNamespace
 import time,jwt
 private=rsa.generate_private_key(public_exponent=65537,key_size=2048)
 class Keys:
  def __init__(self,url): pass
  def get_signing_key_from_jwt(self,token):return SimpleNamespace(key=private.public_key())
 monkeypatch.setattr(main.jwt,'PyJWKClient',Keys)
 monkeypatch.setenv('OIDC_JWKS_URL','https://identity.example.com/jwks');monkeypatch.setenv('OIDC_ISSUER','https://identity.example.com');monkeypatch.setenv('OIDC_AUDIENCE','rich-api')
 main.app.dependency_overrides.clear()
 with main.engine.begin() as c:
  c.execute(text('INSERT INTO members(tenant,subject,role) VALUES (:t,:s,:r)'),{'t':'signed','s':'real-user','r':'analyst'})
 claims={'iss':'https://identity.example.com','aud':'rich-api','sub':'real-user','exp':int(time.time())+300}
 def request(changes={},tenant='signed'):
  token=jwt.encode({**claims,**changes},private,algorithm='RS256');return client.get('/v1/projects',headers={'Authorization':'Bearer '+token,'X-Tenant-ID':tenant})
 assert request().status_code==200
 assert request({'aud':'wrong'}).status_code==401
 assert request({'iss':'https://evil.example.com'}).status_code==401
 assert request({'exp':1}).status_code==401
 assert request(tenant='unrelated').status_code==403
 bad=jwt.encode(claims,'x'*32,algorithm='HS256')
 assert client.get('/v1/projects',headers={'Authorization':'Bearer '+bad,'X-Tenant-ID':'signed'}).status_code==401
