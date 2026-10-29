import sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from core import *
class FeedTests(unittest.TestCase):
 def setUp(self):
  self.s={'title':'صوت & معرفة','description':'بودكاست تجريبي','website':'https://example.com','artwork':'https://example.com/art.jpg'}
  self.e={'title':'الحلقة <1>','description':'أهلاً & مرحباً','guid':'urn:uuid:fixed','media_url':'https://media.example.com/1.mp3','length':100,'mime':'audio/mpeg','rights':True,'consent':True,'status':'published','published_at':'2026-01-01T00:00:00+00:00'}
 def xml(self,items): return render_feed(self.s,items,'https://example.com/rss',datetime(2026,10,17,tzinfo=timezone.utc))
 def test_arabic_escape_and_persistent_guid(self):
  x=ET.fromstring(self.xml([self.e]));self.assertEqual(x.findtext('channel/item/title'),'الحلقة <1>');self.assertEqual(x.findtext('channel/item/guid'),'urn:uuid:fixed')
 def test_draft_and_future_excluded(self):
  self.assertEqual(len(ET.fromstring(self.xml([{**self.e,'status':'draft'},{**self.e,'published_at':'2030-01-01T00:00:00Z'}])).findall('channel/item')),0)
 def test_duplicate_guid(self):
  with self.assertRaises(ValueError): self.xml([self.e,{**self.e,'media_url':'https://media.example.com/2.mp3'}])
 def test_duplicate_enclosure(self):
  with self.assertRaises(ValueError): self.xml([self.e,{**self.e,'guid':'different'}])
 def test_invalid_media_or_rights(self):
  for k,v in [('length',-1),('mime','text/html'),('media_url','http://bad'),('rights',False),('consent',False)]:
   with self.subTest(k=k),self.assertRaises(ValueError): self.xml([{**self.e,k:v}])
 def test_naive_time_rejected(self):
  with self.assertRaises(ValueError): self.xml([{**self.e,'published_at':'2026-01-01T00:00:00'}])
 def test_namespace(self):
  x=ET.fromstring(self.xml([{**self.e,'transcript_url':'https://example.com/t.vtt'}]));self.assertIsNotNone(x.find('channel/item/podcast:transcript',NS))
 def test_roles(self):
  self.assertTrue(can('owner','publish'));self.assertFalse(can('editor','publish'));self.assertTrue(can('reviewer','approve'));self.assertFalse(can('analyst','write'))
if __name__=='__main__': unittest.main()
