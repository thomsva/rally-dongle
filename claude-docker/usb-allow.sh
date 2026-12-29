#!/usr/bin/env bash
# Usage: sudo usb-allow.sh [vendor:product]
# The container must be started with: --device-cgroup-rule='c 189:* rw'
set -euo pipefail

image="rally-dongle-claude"
id="${1:-0483:3754}"

container=$(docker ps -q --filter "ancestor=$image")
[[ $(wc -w <<< "$container") == 1 ]] || { echo "Need exactly one running $image container"; exit 1; }
cpid=$(docker inspect -f '{{.State.Pid}}' "$container")
read -r _ bus _ dev _ < <(lsusb -d "$id") || { echo "$id not found"; exit 1; }

node="/dev/bus/usb/$bus/${dev%:}"
target="/proc/$cpid/root$node"
trap 'rm -f "$target"' EXIT
mkdir -p "${target%/*}"
cp -a "$node" "$target"   # copies the device file itself
chmod 666 "$target"

read -rsn1 -p "Allowed $id. Press any key to revoke."
echo