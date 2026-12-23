export CI=1 WRANGLER_SEND_METRICS=false CF_SEND_METRICS=false
npm i -g cf >/dev/null 2>&1; cf --version
mkdir -p t2 && cd t2
echo "== A new project"
cf init new-worker </dev/null >/dev/null 2>&1; echo "EXIT init=$?"; cd new-worker
cat cloudflare.config.ts; ls src test
(timeout 90 npm run dev > ../dev.log 2>&1 &) ; sleep 45; grep -i "http://localhost\|127.0.0.1\|error" ../dev.log | head; curl -s -m 10 http://localhost:5173/ ; echo " <- curl 5173"; curl -s -m 10 http://localhost:8787/ ; echo " <- curl 8787"
npm run build 2>&1 | tail -8; echo "EXIT build=${PIPESTATUS[0]}"
npm test 2>&1 | tail -8; echo "EXIT test=${PIPESTATUS[0]}"
cd ..
echo "== B existing wrangler project from create-cloudflare@2"
npm create cloudflare@2 old-app -- --type=hello-world --lang=ts --no-deploy --no-git --no-agents </dev/null >/dev/null 2>&1; echo "EXIT create2=$?"; cd old-app
cf init </dev/null 2>&1 | tail -15; echo "EXIT init-nodir=${PIPESTATUS[0]}"
cf init . </dev/null 2>&1 | tail -20; echo "EXIT init-dot=${PIPESTATUS[0]}"
ls; git diff --stat 2>/dev/null
echo "== C framework flag"
cd ..; npm create cloudflare@latest x -- --framework=react </dev/null 2>&1 | grep -v "npm error" | tail -6; echo "EXIT fw=${PIPESTATUS[0]}"
