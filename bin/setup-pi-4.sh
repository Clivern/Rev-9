#!/usr/bin/env bash

# setup-pi.sh: install git + arduino-cli and configure the MOTD on Raspberry Pi 4 (Raspberry Pi OS / Debian)
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo bash setup-pi.sh" >&2
  exit 1
fi

echo "==> Checking hardware"
MODEL=$(tr -d '\0' < /proc/device-tree/model 2>/dev/null || echo "unknown")
echo "    Detected: $MODEL"
if [[ "$MODEL" != *"Raspberry Pi 4"* ]]; then
  echo "    WARNING: this script targets Raspberry Pi 4; continuing anyway." >&2
fi

echo "==> Installing packages (git, libpam-motd, curl)"
apt-get update
apt-get install -y git libpam-motd curl ca-certificates

echo "==> Installing arduino-cli to /usr/local/bin"
if ! command -v arduino-cli >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/arduino/arduino-cli/master/install.sh \
    | sh -s -- -b /usr/local/bin
fi
arduino-cli version

echo "==> Configuring MOTD"
# Remove the static Debian banner
truncate -s 0 /etc/motd

# Disable the default dynamic scripts (e.g. 10-uname, the "Linux host ... aarch64" line)
for f in /etc/update-motd.d/*; do
  [[ "$(basename "$f")" == "10-pi-info" ]] && continue
  [[ -x "$f" ]] && chmod -x "$f"
done

# Write the live system-info banner
cat > /etc/update-motd.d/10-pi-info <<'EOF'
#!/bin/sh
CYAN='\033[1;36m'; GREEN='\033[1;32m'; RESET='\033[0m'

# 20-cell usage bar: $1 = percent
bar() {
  pct=$1; width=20
  filled=$(( pct * width / 100 ))
  i=0; out=""
  while [ "$i" -lt "$width" ]; do
    if [ "$i" -lt "$filled" ]; then out="${out}▓"; else out="${out}░"; fi
    i=$((i + 1))
  done
  printf '%s' "$out"
}

HOST=$(hostname)
OS=$(. /etc/os-release && echo "$PRETTY_NAME")
UP=$(uptime -p | sed 's/^up //')
LOAD=$(awk '{print $1"  "$2"  "$3}' /proc/loadavg)
MEM=$(free -h | awk '/Mem:/{print $3" / "$2}')
MEM_PCT=$(free | awk '/Mem:/{printf "%d", $3*100/$2}')
DISK=$(df -h / | awk 'NR==2{print $3" / "$2}')
DISK_PCT=$(df / | awk 'NR==2{gsub("%","",$5); print $5}')
TEMP=$(vcgencmd measure_temp 2>/dev/null | cut -d= -f2 | sed "s/'C/ °C/")

# Box rule built per character, because tr breaks multi-byte characters
RULE=""
i=0
while [ "$i" -lt 42 ]; do RULE="${RULE}─"; i=$((i + 1)); done

printf "\n"
printf "  ${GREEN}╭%s╮${RESET}\n" "$RULE"
printf "  ${GREEN}│${RESET}  %-40s${GREEN}│${RESET}\n" "$HOST"
printf "  ${GREEN}│${RESET}  %-40s${GREEN}│${RESET}\n" "$OS"
printf "  ${GREEN}╰%s╯${RESET}\n\n" "$RULE"

printf "  ${CYAN}%-9s${RESET}%s\n"           "Uptime" "$UP"
printf "  ${CYAN}%-9s${RESET}%s\n"           "Load"   "$LOAD"
printf "  ${CYAN}%-9s${RESET}%s  %s  %s%%\n" "Memory" "$(bar "$MEM_PCT")"  "$MEM"  "$MEM_PCT"
printf "  ${CYAN}%-9s${RESET}%s  %s  %s%%\n" "Disk /" "$(bar "$DISK_PCT")" "$DISK" "$DISK_PCT"
printf "  ${CYAN}%-9s${RESET}%s\n\n"         "Temp"   "$TEMP"
EOF
chmod +x /etc/update-motd.d/10-pi-info

# Make sure PAM shows the MOTD for SSH logins
grep -q 'pam_motd' /etc/pam.d/sshd || echo 'session optional pam_motd.so' >> /etc/pam.d/sshd

# Make sure sshd doesn't print /etc/motd itself
if grep -q '^PrintMotd' /etc/ssh/sshd_config; then
  sed -i 's/^PrintMotd.*/PrintMotd no/' /etc/ssh/sshd_config
else
  echo 'PrintMotd no' >> /etc/ssh/sshd_config
fi

echo "==> Validating and restarting SSH"
sshd -t
systemctl restart ssh

echo
echo "Done. Open a NEW SSH session to check the banner (keep this one open until it works)."
echo "Next, as your normal user, run: arduino-cli config init && arduino-cli core update-index"
