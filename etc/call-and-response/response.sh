#!/usr/bin/env bash
echo "up=$(awk '{print int($1)}' /proc/uptime)s load=$(cut -d' ' -f1-3 /proc/loadavg)"
free -m | awk '/Mem|Swap/{printf "%s %s/%sMB  ", $1, $3, $2} END{print ""}'
sensors 2>/dev/null | grep -E 'Tctl|edge|Composite' | tr '\n' ' '; echo ""
lsblk -no NAME,MOUNTPOINT | awk '$2!=""{printf "%s->%s  ", $1, $2} END{print ""}'
echo "containers=$(docker ps --format '{{.Names}}' 2>/dev/null | paste -sd, -)"
journalctl -k --since "2 minutes ago" -p warning..emerg --no-pager -q | tail -5
ps -eo comm,%cpu,%mem --sort=-%cpu | head -4 | tail -3 | tr '\n' ' '; echo ""
