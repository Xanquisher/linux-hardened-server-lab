#!/usr/bin/env bash
# Maintainer test: for each challenge, break it, confirm verify.sh detects it, reset, confirm recovery.
# Run as root on srv1:  sudo bash selftest.sh
D=$(dirname "$0"); ok=0; bad=0
bash $D/challenges.sh reset all >/dev/null 2>&1; sleep 2
bash $D/verify.sh >/dev/null 2>&1 || { echo "baseline unhealthy, fix first"; bash $D/verify.sh; exit 1; }
for n in 1 2 3 4 5 6 7; do
  bash $D/challenges.sh break $n >/dev/null 2>&1; sleep 4
  if bash $D/verify.sh >/dev/null 2>&1; then echo "challenge $n: NOT DETECTED (verify still passes)"; bad=$((bad+1)); else echo "challenge $n: detected"; fi
  bash $D/challenges.sh reset $n >/dev/null 2>&1; sleep 4
  if bash $D/verify.sh >/dev/null 2>&1; then ok=$((ok+1)); else echo "challenge $n: RESET FAILED"; bash $D/verify.sh | grep FAIL; bad=$((bad+1)); fi
done
echo "selftest: $ok recovered, $bad problems"; [ "$bad" -eq 0 ]
