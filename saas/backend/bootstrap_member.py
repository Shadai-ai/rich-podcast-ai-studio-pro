"""Trusted administrator CLI, not a public onboarding endpoint."""
import argparse
from sqlalchemy import text
from main import engine,init_db
from core import ROLES
p=argparse.ArgumentParser();p.add_argument('tenant');p.add_argument('subject');p.add_argument('role',choices=ROLES);a=p.parse_args();init_db()
with engine.begin() as c:
 c.execute(text('INSERT INTO members(tenant,subject,role) VALUES (:t,:s,:r)'),{'t':a.tenant,'s':a.subject,'r':a.role})
print('Membership created; no credentials issued.')
