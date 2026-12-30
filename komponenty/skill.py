#!/usr/bin/env python3
"""Prida do Open WebUI navod (skill) na rozbor firmveru. Spusta sa ako pouzivatel openwebui: skill.py <navod.md>  (navod moze prist aj zo stdin: -)"""
import sqlite3, sys, time
t = sys.stdin.read() if sys.argv[1] == "-" else open(sys.argv[1], encoding="utf-8").read()
c = sqlite3.connect("/opt/ai/open-webui/data/webui.db")
u = c.execute("select id from user where role='admin' order by created_at limit 1").fetchone()[0]
stlpce = [r[1] for r in c.execute("pragma table_info(skill)")]
v = dict(id="firmware-re-workflow", user_id=u, name="Firmware RE workflow", description="Postup pri rozbore firmveru cez rea nastroje",
         content=t, meta="{}", is_active=1, created_at=int(time.time()), updated_at=int(time.time()))
k = [x for x in v if x in stlpce]
c.execute("insert or ignore into skill(%s) values(%s)" % (",".join(k), ",".join("?" * len(k))), [v[x] for x in k]); c.commit()
print("Navod pridany.")
