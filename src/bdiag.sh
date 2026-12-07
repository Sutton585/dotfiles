bdiag() {
  local out="$HOME/diag.txt"
  {
    echo "=== TIME & KERNEL ==="
    date; uname -r; uptime -s
    echo -e "\n=== NETWORK ==="
    ip -br a
    ip route | head -5
    systemctl is-active NetworkManager systemd-networkd connman tailscaled sshd 2>&1
    echo -e "\n=== BOOTS & LAST ==="
    journalctl --list-boots --no-pager | tail -8
    last -x -n 10 reboot shutdown
    echo -e "\n=== DISKS & MOUNTS ==="
    lsblk -f
    df -h / /mnt/toph /mnt/aang /mnt/zuko 2>&1
    echo -e "\n=== BOOT -1 ERRORS ==="
    journalctl -b -1 -p warning..emerg --no-pager | tail -50
    echo -e "\n=== BOOT -1 TAIL ==="
    journalctl -b -1 -n 60 --no-pager
    echo -e "\n=== CURRENT BOOT ERRORS ==="
    journalctl -b -p err..emerg --no-pager | tail -40
    echo -e "\n=== SENSORS ==="
    sensors 2>&1
  } > "$out" 2>&1
  lsusb -t
  echo -e "\n=== POWER / HDD  ===" 
  journalctl -k -b -1 | grep -iE "usb|reset|over-current|i/o error|ext4|ntfs" | tail -30
 
  echo "=== QUICK SCREEN SUMMARY (Full log in $out) ==="
  ip -br a
  echo "--- BOOT -1 LAST 15 ---"
  journalctl -b -1 -n 15 --no-pager
  echo "--- CURRENT BOOT ERRORS ---"
  journalctl -b -p err..emerg -n 15 --no-pager
}
