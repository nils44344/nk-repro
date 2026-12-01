#!/usr/bin/env bash
# Usage: cases.sh <label>   (uses the python on PATH; fresh venv per case)
set +e
LABEL="$1"; D="$(cd "$(dirname "$0")" && pwd)"
echo "===== PYTHON $LABEL: $(python -VV)"
run_case () {   # $1 = case name, $2.. = pip specs
  NAME="$1"; shift
  V="/tmp/v-$LABEL-$NAME"; python -m venv "$V"; "$V/bin/python" -m pip install -q --upgrade pip >/dev/null 2>&1
  echo "--- [$LABEL] $NAME: pip install $*"
  "$V/bin/python" -m pip install -q "$@" 2>&1 | tail -3
  "$V/bin/python" -m pip list 2>/dev/null | grep -i -E "^ansible(-core|-lint|-compat)? " 
  echo "\$ ansible --version"; "$V/bin/ansible" --version 2>&1 | tail -12; echo "exit=$?"
  echo "\$ ansible-playbook play.yml"; "$V/bin/ansible-playbook" "$D/play.yml" 2>&1 | grep -E "msg|ok=|Error|error|Traceback|File \"" | head -20; echo "exit=${PIPESTATUS[0]}"
  if [ -x "$V/bin/ansible-lint" ]; then echo "\$ ansible-lint play.yml"; "$V/bin/ansible-lint" --offline "$D/play.yml" 2>&1 | tail -6; echo "exit=${PIPESTATUS[0]}"; fi
}
run_case core221 "ansible-core==2.21.7"
run_case core222 "ansible-core==2.22.1"
run_case ansible14 "ansible==14.*"
run_case ansible15 "ansible==15.0.0"
run_case lint-core221 "ansible-lint==26.11.1" "ansible-core==2.21.7"
run_case lint-latest "ansible-lint==26.11.1"
echo "===== END $LABEL"
