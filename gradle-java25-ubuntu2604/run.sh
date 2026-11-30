#!/usr/bin/env bash
# Usage: run.sh <label> <gradle-version> [projectdir]
# Points the committed 8.5 wrapper at <gradle-version>, prints java/image versions, runs ./gradlew build.
set -u
LABEL="$1"; GV="$2"; P="${3:-work}"
cd "$P"
sed -i "s|^distributionUrl=.*|distributionUrl=https\\://services.gradle.org/distributions/gradle-${GV}-bin.zip|" gradle/wrapper/gradle-wrapper.properties
echo "== $LABEL: wrapper properties"; cat gradle/wrapper/gradle-wrapper.properties
echo "== $LABEL: image ImageOS=${ImageOS:-} ImageVersion=${ImageVersion:-} os=$(. /etc/os-release; echo "$PRETTY_NAME")"
echo "== $LABEL: JAVA_HOME=${JAVA_HOME:-unset}"; env | grep -E '^JAVA_HOME_' | sort || true
echo "== $LABEL: java -version"; java -version 2>&1
chmod +x gradlew
./gradlew build --no-daemon --stacktrace > build.log 2>&1; rc=$?
echo "== $LABEL: ./gradlew build exit=$rc (first 40 lines of output)"; head -40 build.log
echo "== $LABEL: error lines"; grep -nE 'major version|BUG!|FAILURE|What went wrong|BUILD (SUCCESSFUL|FAILED)|Unsupported' build.log | head -20
jv=$(java -version 2>&1 | head -1)
echo "RESULT label=$LABEL gradle=$GV image=${ImageVersion:-} imageos=${ImageOS:-} java=\"$jv\" exit=$rc"
exit 0
