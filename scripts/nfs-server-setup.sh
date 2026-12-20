#!/bin/bash
# Task 4: NFS server for MySQL and WordPress data (single-node lab).
# The export is limited to 127.0.0.1, so only this server can mount it.
set -euo pipefail
apt-get install -y nfs-kernel-server
mkdir -p /srv/nfs/mysql /srv/nfs/wordpress
chown -R nobody:nogroup /srv/nfs
chmod -R 777 /srv/nfs
grep -q "^/srv/nfs " /etc/exports || echo "/srv/nfs 127.0.0.1(rw,sync,no_subtree_check,no_root_squash)" >> /etc/exports
exportfs -rav
systemctl enable --now nfs-kernel-server
systemctl restart nfs-kernel-server
echo "=== Exports ==="
showmount -e 127.0.0.1
