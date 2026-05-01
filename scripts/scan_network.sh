#!/bin/bash
set -euo pipefail

NETWORK="${1:-192.168.56.0/24}"
RESULTS="/vagrant/results/nmap"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

mkdir -p "$RESULTS"

echo "=== DISCOVERY ==="
nmap -sn "$NETWORK" \
  -oX "$RESULTS/discovery_$TIMESTAMP.xml" \
  -oN "$RESULTS/discovery_$TIMESTAMP.txt"

echo "=== PORT SCAN ==="
nmap -sS -p- -T4 "$NETWORK" \
  -oX "$RESULTS/ports_$TIMESTAMP.xml" \
  -oN "$RESULTS/ports_$TIMESTAMP.txt"

echo "=== VULN SCAN ==="
nmap --script=vuln -sV "$NETWORK" \
  -oX "$RESULTS/vuln_$TIMESTAMP.xml" \
  -oN "$RESULTS/vuln_$TIMESTAMP.txt"

echo "[+] Done. Results in $RESULTS"