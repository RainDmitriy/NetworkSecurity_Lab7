#!/bin/bash
set -euo pipefail

echo "[*] Fixing Kali repositories..."

cat > /etc/apt/sources.list <<EOF
deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware
EOF

echo "[*] APT config tuning..."

cat > /etc/apt/apt.conf.d/99custom <<EOF
Acquire::Retries "5";
Acquire::http::Timeout "30";
Acquire::https::Timeout "30";
EOF

echo "[*] Cleaning cache..."
apt-get clean

echo "[*] Updating package lists..."

for i in {1..5}; do
  echo "[*] apt update attempt $i..."
  if apt-get update; then
    break
  fi
  sleep 5
done

echo "[*] Installing base tools..."

PACKAGES=(
  nmap
  net-tools
  iputils-ping
  curl
  jq
  python3
  python3-pip
  xmlstarlet
)

for i in {1..5}; do
  echo "[*] apt install attempt $i..."
  if apt-get install -y "${PACKAGES[@]}"; then
    break
  fi
  sleep 5
done

echo "[*] Verifying installation..."

nmap --version || { echo "nmap install failed"; exit 1; }

echo "[*] Installing Python libs..."
pip3 install --no-cache-dir pandas openpyxl jinja2 || true

echo "[+] Attacker setup completed!"