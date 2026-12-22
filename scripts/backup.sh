#!/bin/bash
set -euo pipefail

: "${BACKUP_BUCKET:?BACKUP_BUCKET é obrigatório}"
world_dir=/srv/minecraft
archive_dir=$(mktemp -d /var/tmp/minecraft-backup.XXXXXXXX)
restart_required=0

cleanup() {
  local status=$?
  trap - EXIT
  if (( restart_required )); then
    systemctl start minecraft.service || status=1
  fi
  rm -rf -- "$archive_dir" || status=1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

exec 9>/run/lock/minecraft-world.lock
if ! flock -n 9; then
  echo "O mundo já está em manutenção." >&2
  exit 1
fi

if systemctl is-active --quiet minecraft.service; then
  restart_required=1
  systemctl stop minecraft.service
  if [[ "$(systemctl show -p Result --value minecraft.service)" != success ]]; then
    echo "Minecraft não encerrou normalmente. Backup cancelado." >&2
    exit 1
  fi
fi

if [[ ! -s "$world_dir/world/level.dat" ]]; then
  echo "O mundo ainda não foi criado ou está incompleto." >&2
  exit 1
fi

archive="world-$(date -u +%Y%m%dT%H%M%SZ)-${archive_dir##*.}.tar.gz"
tar --exclude=./logs --exclude=./libraries --exclude=./versions \
  -czf "$archive_dir/$archive" -C "$world_dir" .

# O envio não precisa manter o jogo indisponível.
if (( restart_required )); then
  systemctl start minecraft.service
  restart_required=0
fi
aws s3 cp "$archive_dir/$archive" "s3://$BACKUP_BUCKET/world/$archive" --only-show-errors
echo "Backup gravado em s3://$BACKUP_BUCKET/world/$archive"
