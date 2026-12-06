#!/usr/bin/env bash
# Round 2, astro latest (7.4.14) only: proxies that send X-Forwarded-Host (Host = the upstream address, as nginx sends
# by default), an entry with hostname only, and the 7.4.14 workaround (drop port) next to the regression.
set -u
W=$HOME/a403b; mkdir -p $W/src/pages; cd $W
h(){ echo; echo "=================== $* ==================="; }
PORT=4390
h "0. versions"
echo '{"name":"a403b","private":true,"type":"module"}' > package.json
npm i --no-audit --no-fund astro@latest @astrojs/node@latest > install.log 2>&1 || tail -20 install.log
echo "node $(node -v)  npm $(npm -v)  astro $(node -p "require('./node_modules/astro/package.json').version")  @astrojs/node $(node -p "require('./node_modules/@astrojs/node/package.json').version")"
cat > src/pages/index.astro <<'ASTRO'
---
export const prerender = false;
let posted = null;
if (Astro.request.method === 'POST') { posted = (await Astro.request.formData()).get('name'); }
---
{JSON.stringify({ method: Astro.request.method, url: Astro.url.href, clientAddress: Astro.clientAddress, posted })}
ASTRO
sec(){ case $1 in
  hostonly)  echo "{ allowedDomains: [{ hostname: 'app.example' }] }";;
  noport)    echo "{ allowedDomains: [{ hostname: 'app.example', protocol: 'https' }] }";;
  port443)   echo "{ allowedDomains: [{ hostname: 'app.example', protocol: 'https', port: '443' }] }";;
  none)      echo "{}";;
esac; }
req(){ local label=$1; shift
  code=$(curl -s -m 10 -o $W/body.txt -w '%{http_code}' "$@" http://127.0.0.1:$PORT/ || echo ERR)
  echo "RESULT $CFG | $label | http=$code | body=$(tr '\n' ' ' < $W/body.txt | sed 's/&quot;/"/g; s/<!DOCTYPE html>//' | cut -c1-200)"; }
for CFG in hostonly noport port443 none; do
  h "config $CFG"
  echo "import node from '@astrojs/node';
export default { output: 'server', adapter: node({ mode: 'standalone' }), security: $(sec $CFG) };" > astro.config.mjs; cat astro.config.mjs
  rm -rf dist; npx astro build > build.log 2>&1 || { echo BUILD FAILED; tail -20 build.log; continue; }
  HOST=127.0.0.1 PORT=$PORT setsid node dist/server/entry.mjs > server.log 2>&1 &
  pid=$!
  for i in $(seq 1 30); do curl -s -o /dev/null http://127.0.0.1:$PORT/ && break; sleep 0.5; done
  F=(-H 'X-Forwarded-For: 203.0.113.7' -H 'Origin: https://app.example' -d 'name=test')
  req "POST Host=app.example xfp=https" -H 'Host: app.example' -H 'X-Forwarded-Proto: https' "${F[@]}"
  req "POST Host=app.example xfp=HTTPS" -H 'Host: app.example' -H 'X-Forwarded-Proto: HTTPS' "${F[@]}"
  req "POST Host=app.example no xfp" -H 'Host: app.example' "${F[@]}"
  req "POST Host=127.0.0.1:4390 xfh=app.example xfp=https" -H 'X-Forwarded-Host: app.example' -H 'X-Forwarded-Proto: https' "${F[@]}"
  req "POST Host=127.0.0.1:4390 xfh=app.example no xfp" -H 'X-Forwarded-Host: app.example' "${F[@]}"
  kill -TERM -- -$pid 2>/dev/null; sleep 1; kill -KILL -- -$pid 2>/dev/null
  echo "--- server log ---"; head -10 server.log
done
