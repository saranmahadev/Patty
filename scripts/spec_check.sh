#!/usr/bin/env bash
# Fails if a criterion marked done ([x]) in specs/features has no test mentioning its ID.
set -u
cd "$(dirname "$0")/.."
missing=0
for id in $(grep -rhoE '^\- \[x\] [A-Z]+-[0-9]+' specs/features | awk '{print $3}'); do
  if ! grep -rq "$id" test; then echo "no test for $id"; missing=1; fi
done
[ $missing -eq 0 ] && echo "spec check ok"
exit $missing
