#!/usr/bin/env bash
# Astro checkOrigin 403 "Cross-site POST ..." behind a TLS proxy: allowedDomains with/without port '443',
# X-Forwarded-Proto https vs HTTPS, on astro 7.4.13, 7.4.14 and the latest release (@astrojs/node standalone).
set -u
W=$HOME/a403; mkdir -p $W; cd $W
h(){ echo; echo "=================== $* ==================="; }
PORT=4390
LATEST=$(npm view astro version)
NODEV=$(npm view @astrojs/node version)

h "0. versions"
echo "node $(node -v)  npm $(npm -v)  astro latest on npm: $LATEST  @astrojs/node latest on npm: $NODEV"
npm view astro dist-tags --json
VERS="7.4.13 7.4.14"; [ "$LATEST" != "7.4.14" ] && [ "$LATEST" != "7.4.13" ] && VERS="$VERS $LATEST"
echo "versions to test: $VERS (latest = $LATEST)"

# config name -> security block
sec(){ case $1 in
  port443)      echo "{ allowedDomains: [{ hostname: 'app.example', protocol: 'https', port: '443' }] }";;
  noport)       echo "{ allowedDomains: [{ hostname: 'app.example', protocol: 'https' }] }";;
  none)         echo "{}";;
  port443-off)  echo "{ allowedDomains: [{ hostname: 'app.example', protocol: 'https', port: '443' }], checkOrigin: false }";;
  none-off)     echo "{ checkOrigin: false }";;
esac; }

# start server in its own process group, wait for it, run requests, kill the group
req(){ # $1 label, rest curl args
  local label=$1; shift
  code=$(curl -s -m 10 -o $W/body.txt -w '%{http_code}' "$@" http://127.0.0.1:$PORT/ || echo ERR)
  echo "RESULT $CASE | $label | http=$code | body=$(tr '\n' ' ' < $W/body.txt | cut -c1-200)"
}
run_case(){ # $1 version dir, $2 config
  local dir=$1 cfg=$2
  CASE="astro $(node -p "require('$dir/node_modules/astro/package.json').version") | cfg=$cfg"
  cd $dir
  cat > astro.config.mjs <<EOF
import node from '@astrojs/node';
export default { output: 'server', adapter: node({ mode: 'standalone' }), security: $(sec $cfg) };
EOF
  echo "--- astro.config.mjs ($cfg) ---"; cat astro.config.mjs
  rm -rf dist; npx astro build > build.log 2>&1 || { echo "BUILD FAILED"; tail -30 build.log; cd $W; return; }
  HOST=127.0.0.1 PORT=$PORT setsid node dist/server/entry.mjs > server.log 2>&1 &
  local pid=$!
  for i in $(seq 1 30); do curl -s -o /dev/null http://127.0.0.1:$PORT/ && break; sleep 0.5; done
  for xfp in https HTTPS; do
    P=(-H 'Host: app.example' -H "X-Forwarded-Proto: $xfp" -H 'X-Forwarded-For: 203.0.113.7')
    req "GET  xfp=$xfp" "${P[@]}"
    req "POST xfp=$xfp origin=https://app.example" "${P[@]}" -H 'Origin: https://app.example' -d 'name=test'
  done
  req "POST xfp=https origin=https://evil.example" -H 'Host: app.example' -H 'X-Forwarded-Proto: https' -H 'X-Forwarded-For: 203.0.113.7' -H 'Origin: https://evil.example' -d 'name=test'
  req "POST no proxy headers origin=https://app.example" -H 'Origin: https://app.example' -d 'name=test'
  echo "--- 403 response headers (xfp=HTTPS POST) ---"
  curl -s -m 10 -D - -o /dev/null -H 'Host: app.example' -H 'X-Forwarded-Proto: HTTPS' -H 'X-Forwarded-For: 203.0.113.7' -H 'Origin: https://app.example' -d 'name=test' http://127.0.0.1:$PORT/ | tr -d '\r' | grep -iE '^HTTP|content-type' 
  kill -TERM -- -$pid 2>/dev/null; sleep 1; kill -KILL -- -$pid 2>/dev/null
  echo "--- server log ---"; cat server.log | head -20
  cd $W
}

for v in $VERS; do
  h "1. astro $v + @astrojs/node $NODEV"
  d=$W/astro-$v; mkdir -p $d/src/pages; cd $d
  echo '{"name":"a403","private":true,"type":"module"}' > package.json
  npm i --no-audit --no-fund astro@$v @astrojs/node@$NODEV > install.log 2>&1 || { echo "INSTALL FAILED"; tail -20 install.log; }
  echo "installed: astro $(node -p "require('./node_modules/astro/package.json').version"), @astrojs/node $(node -p "require('./node_modules/@astrojs/node/package.json').version")"
  cat > src/pages/index.astro <<'ASTRO'
---
export const prerender = false;
let posted = null;
if (Astro.request.method === 'POST') { posted = (await Astro.request.formData()).get('name'); }
---
{JSON.stringify({ method: Astro.request.method, url: Astro.url.href, clientAddress: Astro.clientAddress, posted })}
ASTRO
  cd $W
  for cfg in port443 noport none port443-off none-off; do
    h "astro $v, config $cfg"; run_case $d $cfg
  done
done

h "2. summary"
echo "(all RESULT lines above; grep RESULT)"
