#!/usr/bin/env bash
# ENOSPC "System limit for number of file watchers reached": which tools hit it, what clears it.
set -u
W=$HOME/enospc; mkdir -p $W; cd $W
h(){ echo; echo "=================== $* ==================="; }
setw(){ sudo sysctl -w fs.inotify.max_user_watches=$1 >/dev/null; echo "max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches) max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)"; }
# start a dev server, wait up to 40 s for HTTP 200 on $2, then stop it; print its log
serve(){ name=$1; port=$2; shift 2; ( "$@" > $W/$name.log 2>&1 & echo $! > $W/$name.pid ); code=000
  for i in $(seq 1 40); do sleep 1; code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$port/ || true); [ "$code" = 200 ] && break; kill -0 $(cat $W/$name.pid) 2>/dev/null || break; done
  alive=$(kill -0 $(cat $W/$name.pid) 2>/dev/null && echo yes || echo no)
  echo "RESULT $name: http=$code process_alive=$alive after ${i}s"
  pkill -P $(cat $W/$name.pid) 2>/dev/null; kill $(cat $W/$name.pid) 2>/dev/null; sleep 1; pkill -f "$port" 2>/dev/null
  echo "--- log (grep watch/ENOSPC/EMFILE/error, first 25) ---"; grep -inE 'enospc|emfile|watch|error|limit' $W/$name.log | head -25
  echo "--- log tail ---"; tail -8 $W/$name.log; }
mkfiles(){ d=$1; n=$2; mkdir -p $d; for i in $(seq 1 $n); do mkdir -p $d/m$i; echo "export const v$i = $i;" > $d/m$i/index.js; done; }

h "0. versions and defaults"
node -v; npm -v; uname -r; nproc; free -m | head -2
echo "default max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches) max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)"
DEFW=$(cat /proc/sys/fs/inotify/max_user_watches)

h "1. plain node fs.watch on 600 dirs, limit 300"
mkfiles $W/plain 600
cat > $W/watch.js <<'JS'
const fs=require('fs'),path=require('path');const root=process.argv[2];let n=0;
for(const d of fs.readdirSync(root)){try{fs.watch(path.join(root,d),()=>{});n++}catch(e){console.log('after',n,'watchers:',e.message,'| code',e.code,'| errno',e.errno,'| syscall',e.syscall);process.exit(1)}}
console.log('watched',n,'dirs, no error');process.exit(0);
JS
setw 300; node $W/watch.js $W/plain; echo "exit $?"
h "1b. fs.watch recursive on the root (600 dirs), limit 300"
node -e "const fs=require('fs');try{const w=fs.watch('$W/plain',{recursive:true},()=>{});w.on('error',e=>{console.log('error event:',e.message,e.code);process.exit(1)});setTimeout(()=>{console.log('no error after 3s');process.exit(0)},3000)}catch(e){console.log('throw:',e.message,e.code);process.exit(1)}"; echo "exit $?"
h "1c. same, limit back to default"
setw $DEFW; node $W/watch.js $W/plain; echo "exit $?"

h "2. Vite 8 project with 600 source dirs"
mkdir -p $W/vite && cd $W/vite && npm init -y >/dev/null && npm i -D vite@8 >/dev/null 2>&1; npx vite --version
mkfiles $W/vite/src 600; echo '<script type="module" src="/src/main.js"></script>' > index.html; echo 'console.log(1)' > src/main.js
setw 300; serve vite-300 5173 npx vite --port 5173 --strictPort
h "2b. Vite, limit 300, server.watch.usePolling"
echo "export default { server: { watch: { usePolling: true } } }" > vite.config.js
serve vite-300-poll 5173 npx vite --port 5173 --strictPort; rm vite.config.js
h "2c. Vite, limit 300, CHOKIDAR_USEPOLLING=1"
CHOKIDAR_USEPOLLING=1 serve vite-300-env 5173 npx vite --port 5173 --strictPort
h "2d. Vite, default limit"
setw $DEFW; serve vite-def 5173 npx vite --port 5173 --strictPort
cd $W

h "3. Next.js 16 dev (Turbopack) with 600 component dirs"
mkdir -p $W/next/app && cd $W/next && npm init -y >/dev/null && npm i next@16 react react-dom >/dev/null 2>&1; npx next --version
echo 'export default function L({children}){return <html><body>{children}</body></html>}' > app/layout.js
echo 'export default function P(){return <p>hi</p>}' > app/page.js
mkfiles $W/next/components 600
setw 300; serve next-300 3000 npx next dev -p 3000
h "3b. Next.js dev, limit 300, WATCHPACK_POLLING=true"
WATCHPACK_POLLING=true serve next-300-poll 3000 npx next dev -p 3000
h "3c. Next.js dev --webpack, limit 300"
serve next-300-webpack 3000 npx next dev --webpack -p 3000
h "3d. Next.js dev, default limit"
setw $DEFW; serve next-def 3000 npx next dev -p 3000
cd $W

h "4. nodemon 3 with 600 dirs, limit 300"
mkdir -p $W/nm && cd $W/nm && npm init -y >/dev/null && npm i -D nodemon@3 >/dev/null 2>&1; npx nodemon --version
mkfiles $W/nm/src 600; echo 'require("http").createServer((q,r)=>r.end("ok")).listen(4000)' > server.js
setw 300; serve nodemon-300 4000 npx nodemon --watch src server.js
h "4b. nodemon, limit 300, --legacy-watch (-L)"
serve nodemon-300-L 4000 npx nodemon -L --watch src server.js
cd $W

h "5. max_user_instances=3: node processes that each fs.watch one dir"
setw $DEFW; sudo sysctl -w fs.inotify.max_user_instances=3 >/dev/null; cat /proc/sys/fs/inotify/max_user_instances
for i in 1 2 3 4 5; do node -e "const fs=require('fs');try{fs.watch('$W/plain/m1',()=>{});console.log('proc $i watching')}catch(e){console.log('proc $i:',e.message,e.code)};setTimeout(()=>{},6000)" & done; sleep 3; wait
DEFI=128; sudo sysctl -w fs.inotify.max_user_instances=$DEFI >/dev/null

h "6. find who holds the watchers (per process count)"
setw $DEFW; node -e "const fs=require('fs'),p=require('path');for(const d of fs.readdirSync('$W/plain'))fs.watch(p.join('$W/plain',d),()=>{});console.log('pid',process.pid,'holding');setTimeout(()=>{},8000)" & sleep 3
for f in /proc/[0-9]*/fd/*; do [ "$(readlink $f 2>/dev/null)" = "anon_inode:inotify" ] || continue; pid=$(echo $f | cut -d/ -f3); fd=$(basename $f); n=$(grep -c '^inotify' /proc/$pid/fdinfo/$fd 2>/dev/null); echo "$n watches pid $pid $(tr '\0' ' ' < /proc/$pid/cmdline | cut -c1-60)"; done | sort -rn | head -8
wait

h "7. the persistent fix: /etc/sysctl.d file + sysctl --system"
setw 300
echo "fs.inotify.max_user_watches=524288" | sudo tee /etc/sysctl.d/60-inotify.conf; sudo sysctl --system 2>&1 | grep -i inotify; cat /proc/sys/fs/inotify/max_user_watches
node $W/watch.js $W/plain; echo "exit $?"
