#!/usr/bin/env bash
set -euo pipefail

EFS_ID="${1:-}"
if [[ -z "$EFS_ID" ]]; then
  echo "Usage: $0 <EFS_FILE_SYSTEM_ID>"
  exit 1
fi

REGION="us-east-1"
SHARED_DIR="/shared"

sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  build-essential \
  openmpi-bin \
  openmpi-common \
  libopenmpi-dev \
  nfs-common \
  python3-full \
  python3-pip \
  python3-dev

pip3 install --break-system-packages --no-cache-dir mpi4py numpy || pip3 install --no-cache-dir mpi4py numpy

sudo mkdir -p "$SHARED_DIR"
EFS_DNS="${EFS_ID}.efs.${REGION}.amazonaws.com"

if ! mountpoint -q "$SHARED_DIR"; then
  sudo mount -t nfs4 -o nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport \
    "${EFS_DNS}:/" "$SHARED_DIR"
fi

if ! grep -q "$EFS_DNS" /etc/fstab; then
  echo "${EFS_DNS}:/ ${SHARED_DIR} nfs4 nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport,_netdev 0 0" | sudo tee -a /etc/fstab
fi

sudo chown -R "$USER:$USER" "$SHARED_DIR"
if [[ ! -e /mnt/efs ]]; then
  sudo ln -s "$SHARED_DIR" /mnt/efs
fi
echo "Setup completed for EFS: $EFS_ID (mounted at $SHARED_DIR, symlink /mnt/efs)"
