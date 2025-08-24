#!/usr/bin/env bash
# ============================================
#  Redis 8.x Installer Script
#  Maintained by JadiBlogger
# ============================================

cat << "EOF"
      _       _ _ _                 _             
     | |     (_) | |               | |            
     | |      _| | |__   ___  _ __ | |__   ___ _ __
     | |     | | | '_ \ / _ \| '_ \| '_ \ / _ \ '__|
     | |____ | | | |_) | (_) | | | | | | |  __/ |   
     |______||_|_|_.__/ \___/|_| |_|_| |_|\___|_|   

             Powered by JadiBlogger 🚀
---------------------------------------------------
EOF

set -e

echo "[*] Backup config & data lama (kalau ada)..."
sudo cp -a /etc/redis/redis.conf /etc/redis/redis.conf.bak.$(date +%F_%T) 2>/dev/null || true
sudo mkdir -p /var/backups/redis && sudo cp -a /var/lib/redis /var/backups/redis.$(date +%F_%T) 2>/dev/null || true

echo "[*] Hapus repo/key lama..."
sudo rm -f /usr/share/keyrings/redis-archive-keyring.gpg
sudo rm -f /etc/apt/sources.list.d/redis.list
sudo rm -f /etc/apt/preferences.d/redis*
sudo apt-get update -y

echo "[*] Import GPG key Redis (via apt-key legacy, cepat & aman)..."
curl -fsSL https://packages.redis.io/gpg | sudo apt-key add -

echo "[*] Tambah repo Redis.io..."
echo "deb https://packages.redis.io/deb $(lsb_release -cs) main" \
| sudo tee /etc/apt/sources.list.d/redis.list >/dev/null

echo "[*] Set apt pinning agar Redis.io menang lawan repo Ubuntu/CloudPanel..."
sudo tee /etc/apt/preferences.d/redis <<'PREF'
Package: redis*
Pin: origin packages.redis.io
Pin-Priority: 1001
PREF

echo "[*] Update package index..."
sudo apt-get update -y

echo "[*] Install Redis 8.x..."
sudo apt-get install -y redis

echo "[*] Enable & start Redis service..."
sudo systemctl enable --now redis-server

echo "[*] Verifikasi versi..."
redis-server -v

echo "---------------------------------------------------"
echo "[✓] Instalasi selesai! Redis berhasil diupgrade."
echo "    Kalau lihat versi di atas 8.x, berarti sukses."
echo "---------------------------------------------------"
