#!/usr/bin/env bash
set -euo pipefail

ROLE="${ROLE:-worker}"
HEAD_IP="${HEAD_IP:-10.0.1.110}"
SSH_USER="${SSH_USER:-$(whoami)}"
SHARED_DIR="${SHARED_DIR:-/shared}"
SHARED_SSH_DIR="${SHARED_DIR}/.ssh"
HOSTFILE="${SHARED_DIR}/hostfile"
SLOTS_PER_NODE="${SLOTS_PER_NODE:-$(nproc)}"
HOSTS_CSV="${HOSTS_CSV:-10.0.1.110}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --role) ROLE="$2"; shift 2 ;;
    --head-ip) HEAD_IP="$2"; shift 2 ;;
    --hosts) HOSTS_CSV="$2"; shift 2 ;;
    --slots) SLOTS_PER_NODE="$2"; shift 2 ;;
    --user) SSH_USER="$2"; shift 2 ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

mkdir -p "${HOME}/.ssh" "${SHARED_DIR}"
chmod 700 "${HOME}/.ssh"

SSH_CONFIG="${HOME}/.ssh/config"
touch "${SSH_CONFIG}"
chmod 600 "${SSH_CONFIG}"

if ! grep -q "# --- HPC-CLUSTER-10-0 ---" "${SSH_CONFIG}"; then
  cat >> "${SSH_CONFIG}" <<EOF

# --- HPC-CLUSTER-10-0 ---
Host 10.0.*
  User ${SSH_USER}
  IdentityFile ${HOME}/.ssh/id_ed25519
  StrictHostKeyChecking accept-new
  UserKnownHostsFile ${HOME}/.ssh/known_hosts
  LogLevel ERROR
  ServerAliveInterval 30
  ServerAliveCountMax 3
EOF
fi

if [[ "${ROLE}" == "head" ]]; then
  mkdir -p "${SHARED_SSH_DIR}"
  chmod 700 "${SHARED_SSH_DIR}"

  if [[ ! -f "${SHARED_SSH_DIR}/id_ed25519" ]]; then
    ssh-keygen -t ed25519 -N "" -C "hpc-head@${HEAD_IP}" -f "${SHARED_SSH_DIR}/id_ed25519"
  fi

  [[ "${SHARED_SSH_DIR}/id_ed25519" -ef "${HOME}/.ssh/id_ed25519" ]] || cp -f "${SHARED_SSH_DIR}/id_ed25519" "${HOME}/.ssh/id_ed25519"
  [[ "${SHARED_SSH_DIR}/id_ed25519.pub" -ef "${HOME}/.ssh/id_ed25519.pub" ]] || cp -f "${SHARED_SSH_DIR}/id_ed25519.pub" "${HOME}/.ssh/id_ed25519.pub"
  chmod 600 "${HOME}/.ssh/id_ed25519"
  chmod 644 "${HOME}/.ssh/id_ed25519.pub"

  : > "${HOSTFILE}"
  IFS=',' read -ra HOST_ARR <<< "${HOSTS_CSV}"
  for ip in "${HOST_ARR[@]}"; do
    ip_trimmed="$(echo "${ip}" | xargs)"
    [[ -n "${ip_trimmed}" ]] && echo "${ip_trimmed} slots=${SLOTS_PER_NODE}" >> "${HOSTFILE}"
  done
  chmod 644 "${HOSTFILE}"
fi

if [[ -f "${SHARED_SSH_DIR}/id_ed25519.pub" ]]; then
  if [[ "${ROLE}" != "head" && -f "${SHARED_SSH_DIR}/id_ed25519" ]]; then
    [[ "${SHARED_SSH_DIR}/id_ed25519" -ef "${HOME}/.ssh/id_ed25519" ]] || cp -f "${SHARED_SSH_DIR}/id_ed25519" "${HOME}/.ssh/id_ed25519"
    chmod 600 "${HOME}/.ssh/id_ed25519"
  fi
  touch "${HOME}/.ssh/authorized_keys"
  chmod 600 "${HOME}/.ssh/authorized_keys"
  PUB_KEY="$(cat "${SHARED_SSH_DIR}/id_ed25519.pub")"
  grep -qxF "${PUB_KEY}" "${HOME}/.ssh/authorized_keys" || echo "${PUB_KEY}" >> "${HOME}/.ssh/authorized_keys"
fi

if [[ -f "${HOSTFILE}" ]]; then
  touch "${HOME}/.ssh/known_hosts"
  chmod 600 "${HOME}/.ssh/known_hosts"
  while read -r host _; do
    [[ -z "${host}" || "${host}" == \#* ]] && continue
    ssh-keygen -R "${host}" -f "${HOME}/.ssh/known_hosts" >/dev/null 2>&1 || true
    ssh-keyscan -H -T 5 "${host}" >> "${HOME}/.ssh/known_hosts" 2>/dev/null || true
  done < "${HOSTFILE}"
fi

echo "Completed setup-node.sh (role=${ROLE}, hostfile=${HOSTFILE})"
