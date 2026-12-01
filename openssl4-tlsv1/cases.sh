#!/usr/bin/env bash
# Usage: cases.sh <python-binary> <label>
# Runs the same calls against one interpreter in a fresh venv. Prints errors verbatim.
set +e
PY="$1"; LABEL="$2"
echo "===== CASE $LABEL ====="
echo "\$ $PY -VV"; "$PY" -VV
echo "\$ $PY -c 'import ssl;print(ssl.OPENSSL_VERSION)'"; "$PY" -c 'import ssl;print(ssl.OPENSSL_VERSION)'
echo "\$ $PY -c 'import sys;print(sys.executable)'"; "$PY" -c 'import sys;print(sys.executable)'
"$PY" -m venv "/tmp/v-$LABEL"; V="/tmp/v-$LABEL/bin/python"
"$V" -m pip install -q --upgrade pip >/dev/null 2>&1

echo "--- [$LABEL] bare attribute"
echo "\$ python -c 'import ssl; ssl.PROTOCOL_TLSv1'"
"$V" -c 'import ssl; ssl.PROTOCOL_TLSv1'; echo "exit=$?"
echo "\$ python -c 'import ssl; print([n for n in dir(ssl) if n.startswith(\"PROTOCOL_\")])'"
"$V" -c 'import ssl; print([n for n in dir(ssl) if n.startswith("PROTOCOL_")])'
echo "\$ python -c 'import ssl; print(ssl.HAS_TLSv1, ssl.HAS_TLSv1_1, ssl.HAS_TLSv1_2, ssl.HAS_TLSv1_3)'"
"$V" -c 'import ssl; print(ssl.HAS_TLSv1, ssl.HAS_TLSv1_1, ssl.HAS_TLSv1_2, ssl.HAS_TLSv1_3)'

for MV in 26.7.0 26.10.0; do
  echo "--- [$LABEL] mysql-connector-python==$MV"
  "$V" -m pip install -q "mysql-connector-python==$MV" 2>&1 | tail -2
  echo "\$ python -c 'import mysql.connector'"
  "$V" -c 'import mysql.connector; print("import ok", mysql.connector.__version__)'; echo "exit=$?"
  echo "\$ python -c 'import mysqlx'"
  "$V" -c 'import mysqlx; print("mysqlx import ok")'; echo "exit=$?"
done

for EV in 9.4.2 9.4.3 8.19.0 8.19.1; do
  echo "--- [$LABEL] elastic-transport==$EV"
  "$V" -m pip install -q "elastic-transport==$EV" 2>&1 | tail -2
  echo "\$ python node.py"
  "$V" "$(dirname "$0")/node.py"; echo "exit=$?"
done

echo "--- [$LABEL] elasticsearch==9.5.1 (pulls elastic-transport)"
"$V" -m pip install -q "elasticsearch==9.5.1" 2>&1 | tail -2
"$V" -c 'import elastic_transport,elasticsearch;print("elastic-transport", elastic_transport.__version__, "elasticsearch", elasticsearch.__versionstr__)'
echo "\$ python -c 'from elasticsearch import Elasticsearch; Elasticsearch(\"https://localhost:9200\")'"
"$V" -c 'from elasticsearch import Elasticsearch; es = Elasticsearch("https://localhost:9200"); print("client built ok")'; echo "exit=$?"
echo "===== END $LABEL ====="
