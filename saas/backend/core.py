"""Pure domain rules. No directory submission or certified download claims."""
from datetime import datetime, timezone
from urllib.parse import urlparse
import xml.etree.ElementTree as ET
from email.utils import format_datetime

NS={'itunes':'http://www.itunes.com/dtds/podcast-1.0.dtd','podcast':'https://podcastindex.org/namespace/1.0','atom':'http://www.w3.org/2005/Atom'}
for k,v in NS.items(): ET.register_namespace(k,v)
ROLES={'owner':{'read','write','approve','publish','billing','members'},'admin':{'read','write','approve','publish','members'},'producer':{'read','write'},'editor':{'read','write'},'reviewer':{'read','approve'},'analyst':{'read'},'billing':{'read','billing'}}
def can(role,action): return action in ROLES.get(role,set())
def https_url(value):
 u=urlparse(value);return u.scheme=='https' and bool(u.hostname) and not u.username and not u.password

def episode_errors(e):
 errors=[]
 if not e.get('title','').strip(): errors.append('title required')
 if not e.get('description','').strip(): errors.append('description required')
 if not e.get('guid'): errors.append('persistent guid required')
 if not https_url(e.get('media_url','')): errors.append('stable HTTPS media_url required')
 if e.get('mime') not in ('audio/mpeg','audio/mp4'): errors.append('supported MIME required')
 if not isinstance(e.get('length'),int) or isinstance(e.get('length'),bool) or e.get('length',0)<=0: errors.append('positive byte length required')
 if not e.get('consent'): errors.append('recording and publication consent required')
 if not e.get('rights'): errors.append('rights clearance required')
 return errors

def render_feed(show,episodes,feed_url,now=None):
 now=now or datetime.now(timezone.utc)
 if not https_url(feed_url) or not https_url(show.get('website','')) or not https_url(show.get('artwork','')): raise ValueError('HTTPS feed, website and artwork required')
 if not show.get('title') or not show.get('description'): raise ValueError('show title and description required')
 root=ET.Element('rss',{'version':'2.0'});ch=ET.SubElement(root,'channel')
 def tag(parent,name,text): ET.SubElement(parent,name).text=str(text)
 tag(ch,'title',show['title']);tag(ch,'description',show['description']);tag(ch,'link',show['website']);tag(ch,'language',show.get('language','ar-AE'))
 ET.SubElement(ch,f"{{{NS['atom']}}}link",{'href':feed_url,'rel':'self','type':'application/rss+xml'})
 tag(ch,f"{{{NS['itunes']}}}author",show.get('author',''))
 tag(ch,f"{{{NS['itunes']}}}explicit",'true' if show.get('explicit') else 'false')
 ET.SubElement(ch,f"{{{NS['itunes']}}}image",{'href':show['artwork']})
 ET.SubElement(ch,f"{{{NS['itunes']}}}category",{'text':show.get('category','Education')})
 seen=set();urls=set()
 for e in episodes:
  if e.get('status')!='published': continue
  stamp=datetime.fromisoformat(e['published_at'].replace('Z','+00:00'))
  if stamp.tzinfo is None: raise ValueError('publication time must have timezone')
  if stamp>now: continue
  errors=episode_errors(e)
  if errors: raise ValueError('; '.join(errors))
  if e['guid'] in seen or e['media_url'] in urls: raise ValueError('duplicate guid or enclosure')
  seen.add(e['guid']);urls.add(e['media_url'])
  item=ET.SubElement(ch,'item');tag(item,'title',e['title']);tag(item,'description',e['description'])
  ET.SubElement(item,'guid',{'isPermaLink':'false'}).text=e['guid'];tag(item,'pubDate',format_datetime(stamp))
  ET.SubElement(item,'enclosure',{'url':e['media_url'],'type':e['mime'],'length':str(e['length'])})
  tag(item,f"{{{NS['itunes']}}}explicit",'true' if e.get('explicit',show.get('explicit')) else 'false')
  for key,name,mime in [('transcript_url','transcript','text/vtt'),('chapters_url','chapters','application/json+chapters')]:
   if e.get(key):
    if not https_url(e[key]): raise ValueError('invalid metadata URL')
    ET.SubElement(item,f"{{{NS['podcast']}}}{name}",{'url':e[key],'type':mime})
 return ET.tostring(root,encoding='utf-8',xml_declaration=True)
