#!/usr/bin/env bash
# Round 3: Next.js edit-served check (parse fixed), instances limit counted per user, sysctl.d file order.
set -u
W=$HOME/enospc3; mkdir -p $W; cd $W
h(){ echo; echo "=================== $* ==================="; }
setw(){ sudo sysctl -w fs.inotify.max_user_watches=$1 >/dev/null; echo "max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches)"; }
DEFW=$(cat /proc/sys/fs/inotify/max_user_watches)
mkfiles(){ d=$1; n=$2; mkdir -p $d; for i in $(seq 1 $n); do mkdir -p $d/m$i; echo "export const v$i = $i;" > $d/m$i/index.js; done; }
start(){ name=$1; port=$2; shift 2; setsid "$@" > $W/$name.log 2>&1 < /dev/null & PG=$!; code=000
  for i in $(seq 1 60); do sleep 1; code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$port/ || true); [ "$code" = 200 ] && break; kill -0 $PG 2>/dev/null || break; done
  echo "START $name: http=$code after ${i}s"; }
stop(){ kill -- -$PG 2>/dev/null; sleep 2; kill -9 -- -$PG 2>/dev/null; sleep 1; }
val(){ curl -s localhost:3000/ | sed 's/<!-- -->//g' | grep -o 'v10=[0-9]* v500=[0-9]*' | head -1; }
h "0. versions"; node -v; echo "default max_user_watches=$DEFW"
mkdir -p $W/next/app && cd $W/next && npm init -y >/dev/null && npm pkg delete type && npm i next@16 react react-dom >/dev/null 2>&1; npx next --version
mkfiles $W/next/components 600
echo 'export default function L({children}){return <html><body>{children}</body></html>}' > app/layout.js
printf 'import { v10 } from "../components/m10/index.js";\nimport { v500 } from "../components/m500/index.js";\nexport default function P(){return <p id="v">v10={v10} v500={v500}</p>}\n' > app/page.js
ntest(){ name=$1; shift; echo 'export const v10 = 10;' > components/m10/index.js; echo 'export const v500 = 500;' > components/m500/index.js
  start $name 3000 "$@"; echo "before: [$(val)]"
  echo 'export const v10 = 11;' > components/m10/index.js; echo 'export const v500 = 501;' > components/m500/index.js; sleep 5
  echo "after edit +5s: [$(val)]"; sleep 5; echo "after edit +10s: [$(val)]"
  echo "--- watcher lines: $(grep -c -iE 'enospc|watch|emfile|limit' $W/$name.log) ---"; grep -iE 'enospc|watch|emfile|limit' $W/$name.log | sed 's/\x1b\[[0-9;]*m//g' | head -4
  echo "--- log tail ---"; tail -4 $W/$name.log | sed 's/\x1b\[[0-9;]*m//g'; stop; }
h "N1. Next.js dev (Turbopack), limit 300"; setw 300; ntest next300 npx next dev -p 3000
h "N2. Next.js dev --webpack, limit 300"; ntest next300wp npx next dev --webpack -p 3000
h "N3. Next.js dev --webpack, limit 300, WATCHPACK_POLLING=true"; ntest next300wppoll env WATCHPACK_POLLING=true npx next dev --webpack -p 3000
h "N4. Next.js dev (Turbopack), limit 100"; setw 100; ntest next100 npx next dev -p 3000
h "N5. Next.js dev (Turbopack), default limit"; setw $DEFW; ntest nextdef npx next dev -p 3000
cd $W
h "I. inotify instances held per user (sudo), then limit = runner's count + 2"
sudo bash -c 'for f in /proc/[0-9]*/fd/*; do [ "$(readlink $f 2>/dev/null)" = anon_inode:inotify ] && stat -c %U /proc/$(echo $f | cut -d/ -f3); done' | sort | uniq -c
USED=$(sudo bash -c 'for f in /proc/[0-9]*/fd/*; do [ "$(readlink $f 2>/dev/null)" = anon_inode:inotify ] && stat -c %U /proc/$(echo $f | cut -d/ -f3); done' | grep -c "^$(whoami)$")
sudo bash -c 'for f in /proc/[0-9]*/fd/*; do [ "$(readlink $f 2>/dev/null)" = anon_inode:inotify ] && p=$(echo $f | cut -d/ -f3) && echo "$(stat -c %U /proc/$p) $(tr "\0" " " < /proc/$p/cmdline | cut -c1-50)"; done' | sort | uniq -c | head -8
LIM=$((USED+2)); sudo sysctl -w fs.inotify.max_user_instances=$LIM >/dev/null; echo "runner user holds $USED; max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)"
mkfiles $W/plain 1
for i in 1 2 3 4 5; do node -e "const fs=require('fs');try{fs.watch('$W/plain/m1',()=>{});console.log('proc $i watching')}catch(e){console.log('proc $i:',e.message,'|',e.code)};setTimeout(()=>{},7000)" & sleep 1; done; sleep 7
sudo sysctl -w fs.inotify.max_user_instances=128 >/dev/null
h "P. sysctl.d file order"
echo "--- files that set inotify ---"; sudo grep -rn inotify /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d /run/sysctl.d 2>/dev/null
echo "fs.inotify.max_user_watches=524288" | sudo tee /etc/sysctl.d/60-inotify.conf >/dev/null; sudo sysctl --system >/dev/null 2>&1; echo "with 60-inotify.conf (524288): now $(cat /proc/sys/fs/inotify/max_user_watches)"
sudo rm /etc/sysctl.d/60-inotify.conf; echo "fs.inotify.max_user_watches=700000" | sudo tee /etc/sysctl.d/99-zz-inotify.conf >/dev/null; sudo sysctl --system >/dev/null 2>&1; echo "with 99-zz-inotify.conf (700000): now $(cat /proc/sys/fs/inotify/max_user_watches)"
echo DONE
