#!/usr/bin/env bash
# Round 2: is an edit in an unwatched folder served? Next.js fixed (no "type": "commonjs"); clean process kills.
set -u
W=$HOME/enospc2; mkdir -p $W; cd $W
h(){ echo; echo "=================== $* ==================="; }
setw(){ sudo sysctl -w fs.inotify.max_user_watches=$1 >/dev/null; echo "max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches) max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)"; }
DEFW=$(cat /proc/sys/fs/inotify/max_user_watches)
mkfiles(){ d=$1; n=$2; mkdir -p $d; for i in $(seq 1 $n); do mkdir -p $d/m$i; echo "export const v$i = $i;" > $d/m$i/index.js; done; }
start(){ name=$1; port=$2; shift 2; setsid "$@" > $W/$name.log 2>&1 < /dev/null & PG=$!; code=000
  for i in $(seq 1 60); do sleep 1; code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$port/ || true); [ "$code" = 200 ] && break; kill -0 $PG 2>/dev/null || break; done
  echo "START $name: http=$code alive=$(kill -0 $PG 2>/dev/null && echo yes || echo no) after ${i}s"; }
stop(){ kill -- -$PG 2>/dev/null; sleep 2; kill -9 -- -$PG 2>/dev/null; sleep 1; echo "inotify instances in use now: $(for f in /proc/[0-9]*/fd/*; do readlink $f 2>/dev/null; done | grep -c anon_inode:inotify)"; }
showlog(){ echo "--- $1 log: watcher lines $(grep -c -iE 'enospc|watch failed|watcher error' $W/$1.log), first 3 ---"; grep -iE 'enospc|watch failed|watcher error|emfile' $W/$1.log | sed 's/\x1b\[[0-9;]*m//g' | head -3; }

h "0. versions"; node -v; uname -r; echo "default max_user_watches=$DEFW"

# ---------- Vite ----------
mkdir -p $W/vite && cd $W/vite && npm init -y >/dev/null && npm pkg delete type && npm i -D vite@8 >/dev/null 2>&1; npx vite --version
mkfiles $W/vite/src 600; echo '<script type="module" src="/src/main.js"></script>' > index.html
printf 'import { v10 } from "./m10/index.js";\nimport { v500 } from "./m500/index.js";\nconsole.log(v10, v500);\n' > src/main.js
vtest(){ name=$1; shift; echo 'export const v10 = 10;' > src/m10/index.js; echo 'export const v500 = 500;' > src/m500/index.js
  start $name 5173 "$@"; curl -s localhost:5173/src/main.js >/dev/null
  echo "before: m10=[$(curl -s localhost:5173/src/m10/index.js | head -1)] m500=[$(curl -s localhost:5173/src/m500/index.js | head -1)]"
  echo 'export const v10 = 11;' > src/m10/index.js; echo 'export const v500 = 501;' > src/m500/index.js; sleep 3
  echo "after edit: m10=[$(curl -s localhost:5173/src/m10/index.js | head -1)] m500=[$(curl -s localhost:5173/src/m500/index.js | head -1)]"
  showlog $name; echo "--- reload/update lines ---"; grep -iE 'reload|update' $W/$name.log | sed 's/\x1b\[[0-9;]*m//g' | head -4; stop; }
h "V1. Vite, limit 300"; setw 300; vtest vite300 npx vite --port 5173 --strictPort
h "V2. Vite, limit 300, server.watch.usePolling"; echo "export default { server: { watch: { usePolling: true } } }" > vite.config.mjs
vtest vite300poll npx vite --port 5173 --strictPort; rm vite.config.mjs
h "V3. Vite, default limit"; setw $DEFW; vtest vitedef npx vite --port 5173 --strictPort
cd $W

# ---------- Next.js ----------
mkdir -p $W/next/app && cd $W/next && npm init -y >/dev/null && npm pkg delete type && npm i next@16 react react-dom >/dev/null 2>&1; npx next --version
mkfiles $W/next/components 600
echo 'export default function L({children}){return <html><body>{children}</body></html>}' > app/layout.js
printf 'import { v10 } from "../components/m10/index.js";\nimport { v500 } from "../components/m500/index.js";\nexport default function P(){return <p id="v">v10={v10} v500={v500}</p>}\n' > app/page.js
ntest(){ name=$1; shift; echo 'export const v10 = 10;' > components/m10/index.js; echo 'export const v500 = 500;' > components/m500/index.js
  start $name 3000 "$@"; echo "before: $(curl -s localhost:3000/ | grep -o 'v10=[^<]*' | sed 's/<!-- -->//g' | head -1)"
  echo 'export const v10 = 11;' > components/m10/index.js; echo 'export const v500 = 501;' > components/m500/index.js; sleep 5
  echo "after edit: $(curl -s localhost:3000/ | grep -o 'v10=[^<]*' | sed 's/<!-- -->//g' | head -1)"; sleep 3
  echo "after edit +3s: $(curl -s localhost:3000/ | grep -o 'v10=[^<]*' | sed 's/<!-- -->//g' | head -1)"
  showlog $name; echo "--- log tail ---"; tail -5 $W/$name.log | sed 's/\x1b\[[0-9;]*m//g'; stop; }
h "N1. Next.js dev (Turbopack), limit 300"; setw 300; ntest next300 npx next dev -p 3000
h "N2. Next.js dev --webpack, limit 300"; ntest next300wp npx next dev --webpack -p 3000
h "N3. Next.js dev --webpack, limit 300, WATCHPACK_POLLING=true"; ntest next300wppoll env WATCHPACK_POLLING=true npx next dev --webpack -p 3000
h "N4. Next.js dev (Turbopack), default limit"; setw $DEFW; ntest nextdef npx next dev -p 3000
cd $W

# ---------- instances ----------
h "I. max_user_instances=3, five node processes each fs.watch one dir (started 1 s apart)"
mkfiles $W/plain 3; sudo sysctl -w fs.inotify.max_user_instances=3 >/dev/null; echo "max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)"
for i in 1 2 3 4 5; do node -e "const fs=require('fs');try{fs.watch('$W/plain/m1',()=>{});console.log('proc $i watching')}catch(e){console.log('proc $i:',e.message,'|',e.code)};setTimeout(()=>{},8000)" & sleep 1; done; sleep 1
echo "--- counting instances per process ---"; for f in /proc/[0-9]*/fd/*; do [ "$(readlink $f 2>/dev/null)" = anon_inode:inotify ] && echo "$(echo $f | cut -d/ -f3) $(tr '\0' ' ' < /proc/$(echo $f | cut -d/ -f3)/cmdline | cut -c1-40)"; done
sleep 8; sudo sysctl -w fs.inotify.max_user_instances=128 >/dev/null

# ---------- persistent fix ----------
h "P. persistent fix: /etc/sysctl.d file + sysctl --system"
setw 300; echo "fs.inotify.max_user_watches=524288" | sudo tee /etc/sysctl.d/60-inotify.conf; sudo sysctl --system 2>&1 | grep -i inotify; echo "now $(cat /proc/sys/fs/inotify/max_user_watches)"
cat > $W/watch.js <<'JS'
const fs=require('fs'),path=require('path');const root=process.argv[2];let n=0;
for(const d of fs.readdirSync(root)){try{fs.watch(path.join(root,d),()=>{});n++}catch(e){console.log('after',n,'watchers:',e.message);process.exit(1)}}
console.log('watched',n,'dirs, no error');process.exit(0);
JS
node $W/watch.js $W/vite/src; echo "exit $?"
echo DONE
