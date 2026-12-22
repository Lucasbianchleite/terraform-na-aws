#!/bin/bash
set -euo pipefail
umask 077
: "${BACKUP_BUCKET:?BACKUP_BUCKET é obrigatório}"

storage=/srv/minecraft
world_dir=$storage/server
pending=$storage/pending
mountpoint -q "$storage" || { echo "Volume do mundo ausente" >&2; exit 1; }
exec 9>/run/lock/minecraft-world.lock
flock -n 9 || { echo "O mundo já está em manutenção." >&2; exit 1; }

upload() {
  local archive=$1
  local dest="s3://$BACKUP_BUCKET/world/${archive##*/}"
  if ! aws s3 cp "$archive" "$dest" --only-show-errors; then
    echo "Envio falhou. Arquivo preservado em $archive" >&2
    return 1
  fi
  echo "Backup gravado em $dest"
  rm -- "$archive"
}

# Resolva a fila antes de produzir mais arquivos, mesmo com o S3 indisponível.
shopt -s nullglob
for archive in "$pending"/world-*.tar.gz; do
  upload "$archive"
done
rm -f -- "$pending"/.partial-*
[[ -s "$world_dir/world/level.dat" ]] || { echo "Mundo incompleto." >&2; exit 1; }

# O tamanho aparente inclui os dados antes da compressão. Reserve mais 512 MiB.
usage=$(cd "$world_dir" && du -sb --exclude='./logs' --exclude='./libraries' --exclude='./versions' .)
available=$(df -B1 --output=avail "$pending" | tail -n 1)
required=$(( ${usage%%[[:space:]]*} + 512 * 1024 * 1024 ))
if (( available < required )); then
  echo "Espaço insuficiente para backup. Necessário: $required bytes. Livre: $available." >&2
  exit 1
fi

partial=$(mktemp "$pending/.partial-XXXXXXXX")
restart_required=0
cleanup() {
  local status=$?
  trap - EXIT
  if (( restart_required )); then
    systemctl start minecraft.service || status=1
  fi
  rm -f -- "$partial" || status=1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if systemctl is-active --quiet minecraft.service; then
  restart_required=1
  systemctl stop minecraft.service
  [[ "$(systemctl show -p Result --value minecraft.service)" == success ]] || exit 1
fi

tar --exclude=./logs --exclude=./libraries --exclude=./versions \
  -czf "$partial" -C "$world_dir" .
archive="$pending/world-$(date -u +%Y%m%dT%H%M%SZ)-${partial##*-}.tar.gz"
mv -- "$partial" "$archive"
if (( restart_required )); then
  systemctl start minecraft.service
  restart_required=0
fi
upload "$archive"
