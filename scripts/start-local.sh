#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

docker compose up -d

export NEXTAUTH_URL="${NEXTAUTH_URL:-http://127.0.0.1:3020}"
export AUTH_URL="${AUTH_URL:-http://127.0.0.1:3020}"

python3 - <<'PY'
import os, subprocess, time, pathlib, urllib.request
root = pathlib.Path('.').resolve()
# stop previous
subprocess.run(['pkill','-f',str(root/'node_modules/.bin/next')], check=False)
subprocess.run(['pkill','-f',str(root)+'.*dm-worker'], check=False)
time.sleep(1)
env=os.environ.copy()
for line in (root/'.env').read_text().splitlines():
    if not line or line.startswith('#') or '=' not in line: continue
    k,v=line.split('=',1); env[k]=v
env['NEXTAUTH_URL']=env.get('NEXTAUTH_URL','http://127.0.0.1:3020')
env['AUTH_URL']=env.get('AUTH_URL', env['NEXTAUTH_URL'])
web=subprocess.Popen(['npm','run','dev','--','-p','3020','-H','127.0.0.1'], cwd=root, env=env, stdin=subprocess.DEVNULL, stdout=open('/tmp/openreply-web.log','w'), stderr=subprocess.STDOUT, start_new_session=True)
worker=subprocess.Popen(['npm','run','worker'], cwd=root, env=env, stdin=subprocess.DEVNULL, stdout=open('/tmp/openreply-worker.log','w'), stderr=subprocess.STDOUT, start_new_session=True)
print(f'started web pid={web.pid} worker pid={worker.pid}')
for _ in range(30):
    try:
        print(urllib.request.urlopen('http://127.0.0.1:3020/api/health', timeout=2).read().decode()); break
    except Exception:
        time.sleep(1)
else:
    raise SystemExit('health check failed')
print('App http://127.0.0.1:3020')
print('Mailpit http://127.0.0.1:18025  (login as ALLOWED_EMAILS address)')
PY
