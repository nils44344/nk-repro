export CI=1 WRANGLER_SEND_METRICS=false CF_SEND_METRICS=false
npm i -g cf >/dev/null 2>&1; cf --version; mkdir -p t3 && cd t3
npm create cloudflare@2 old-app -- --type=hello-world --lang=ts --no-deploy --no-git --no-agents </dev/null >/dev/null 2>&1; echo "EXIT create2=$?"; cd old-app
git init -q; git add -A; git -c user.email=a@b -c user.name=ci commit -qm base
cf migrate --help </dev/null
echo "== migrate"; cf migrate </dev/null 2>&1 | tail -30; echo "EXIT migrate=${PIPESTATUS[0]}"
git status --short; cat cloudflare.config.ts
npm install >/dev/null 2>&1; cf build </dev/null 2>&1 | tail -6; echo "EXIT build=${PIPESTATUS[0]}"
echo "== wrangler still"; npx wrangler --version; (timeout 60 npx wrangler dev --port 8787 > ../w.log 2>&1 &); sleep 30; curl -s -m 8 http://localhost:8787/; echo " <- wrangler dev"
