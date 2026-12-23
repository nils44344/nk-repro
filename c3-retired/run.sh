set -x
export CI=1 WRANGLER_SEND_METRICS=false
node -v; npm -v
npm view create-cloudflare version time.modified
npm view cf name version bin description
mkdir -p t && cd t
# 1 the command every guide shows
npm create cloudflare@latest my-app -- --type=hello-world --lang=ts --no-deploy --no-git </dev/null; echo "EXIT create-latest=$?"; ls -A
npm create cloudflare@latest </dev/null; echo "EXIT bare=$?"
npx -y create-cloudflare@latest my-app2 </dev/null; echo "EXIT npx=$?"; ls -A
yarn create cloudflare my-app3 </dev/null; echo "EXIT yarn=$?"; ls -A
# 2 pin the last 2.x
timeout 600 npm create cloudflare@2 old-app -- --type=hello-world --lang=ts --no-deploy --no-git --no-agents </dev/null 2>&1 | tail -30; echo "EXIT create-2=${PIPESTATUS[0]}"; ls -A old-app
# 3 the replacement the notice names
npm i -g cf; which cf; cf --version; cf init --help
timeout 600 cf init new-worker </dev/null 2>&1 | tail -40; echo "EXIT cf-init=${PIPESTATUS[0]}"; ls -A new-worker; cat new-worker/package.json
