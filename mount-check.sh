#!/bin/bash
#
# Remount missing or stale CIFS volumes from /etc/fstab, backing off
# exponentially (30s doubling to a 30 min cap) between failed attempts.
#
# Basic usage (as root):
#   ./mount-check.sh

delay=30
max_delay=1800

mapfile -t volumes < <(findmnt --fstab -t cifs -no TARGET)

while true; do
  failed=0
  for vol in "${volumes[@]}"; do
    # A stale mount hangs or errors on readdir, so check both.
    if timeout 10 mountpoint -q "$vol" && timeout 10 ls "$vol" >/dev/null 2>&1; then
      continue
    fi
    echo "$(date '+%F %T') Remounting $vol"
    umount -l "$vol" 2>/dev/null
    mount "$vol" || failed=1
  done

  [ "$failed" -eq 0 ] && exit 0

  echo "$(date '+%F %T') Retrying in ${delay}s"
  sleep "$delay"
  delay=$(( delay * 2 > max_delay ? max_delay : delay * 2 ))
done
