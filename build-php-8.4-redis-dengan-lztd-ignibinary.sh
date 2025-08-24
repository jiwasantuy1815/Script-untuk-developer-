#!/usr/bin/env bash
# ============================================
#  Build PhpRedis (PHP 8.4) with igbinary + Zstd
#  Non-interactive; CloudPanel-friendly
#  Maintained by JadiBlogger
# ============================================

set -euo pipefail

banner() {
cat << "EOF"
      _       _ _ _                 _
     | |     (_) | |               | |
     | |      _| | |__   ___  _ __ | |__   ___ _ __
     | |     | | | '_ \ / _ \| '_ \| '_ \ / _ \ '__|
     | |____ | | | |_) | (_) | | | | | | |  __/ |
     |______||_|_|_.__/ \___/|_| |_|_| |_|\___|_|

  Build PhpRedis for PHP 8.4 (igbinary + Zstd) — JadiBlogger 🚀
---------------------------------------------------------------
EOF
}
banner

PHPV_SHORT="8.4"
PHP_FPM_SVC="php${PHPV_SHORT}-fpm"

require_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "[!] $1 not found"; exit 1; }; }

echo "[*] Ensure base tools..."
sudo apt-get update -y
sudo apt-get install -y git autoconf pkg-config build-essential "php${PHPV_SHORT}-dev" libzstd-dev

echo "[*] Remove distro php-redis (avoid conflicts)..."
sudo apt-get purge -y php-redis || true

echo "[*] Remove any old PECL redis & stale INIs..."
if command -v pecl >/dev/null 2>&1; then
  sudo pecl uninstall -r redis || true
fi
sudo rm -f "/etc/php/${PHPV_SHORT}/mods-available/redis.ini"
sudo rm -f "/etc/php/${PHPV_SHORT}/fpm/conf.d/"*redis*.ini
sudo systemctl restart "$PHP_FPM_SVC" || true

echo "[*] Install igbinary if missing..."
if ! php -m | grep -qi '^igbinary$'; then
  require_cmd pecl || { echo "[!] pecl not found. Install: apt-get install -y php-pear"; exit 1; }
  yes '' | sudo pecl install igbinary
  echo "extension=igbinary.so" | sudo tee "/etc/php/${PHPV_SHORT}/mods-available/igbinary.ini" >/dev/null
  sudo phpenmod -v "${PHPV_SHORT}" igbinary
fi

echo "[*] Fetch phpredis source..."
cd /usr/local/src
sudo rm -rf phpredis
sudo git clone --depth 1 https://github.com/phpredis/phpredis.git
cd phpredis

echo "[*] Build with igbinary + zstd..."
phpize
./configure --enable-redis-igbinary=yes --enable-redis-zstd=yes
make -j"$(nproc)"
sudo make install

echo "[*] Enable redis extension..."
echo "extension=redis.so" | sudo tee "/etc/php/${PHPV_SHORT}/mods-available/redis.ini" >/dev/null
sudo phpenmod -v "${PHPV_SHORT}" redis

echo "[*] Restart PHP-FPM..."
sudo systemctl restart "$PHP_FPM_SVC"

echo "[*] Verify compression support:"
php -i | grep -i "Available compression" || true
php -i | grep -i "^redis support" -n || true

echo "---------------------------------------------------"
echo "[✓] Done. Look for 'Available compression: lzf, zstd' above."
echo "    If missing, ensure libzstd-dev installed & rebuild."
echo "---------------------------------------------------"
