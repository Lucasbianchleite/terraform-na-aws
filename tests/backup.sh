#!/bin/bash
# Executa o backup real contra um mundo descartável e substitui só os serviços externos.
set -euo pipefail
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
sed -e 's|^storage=/srv/minecraft$|storage="$sandbox"|' \
    -e 's|/run/lock/minecraft-world.lock|"$sandbox/backup.lock"|' \
    scripts/backup.sh > "$sandbox/run.sh"
mkdir -p "$sandbox/server/world" "$sandbox/server/logs" "$sandbox/pending"
echo mundo > "$sandbox/server/world/level.dat"
echo log > "$sandbox/server/logs/ignorar"
export sandbox BACKUP_BUCKET=test-only

mountpoint() { [[ "$2" == "$sandbox" ]]; }
systemctl() {
  echo "$1" >> "$sandbox/events"
  case "$1" in
    is-active) [[ "$scenario" != stopped ]] ;;
    show) echo success ;;
    start|stop) return 0 ;;
    *) return 1 ;;
  esac
}
aws() {
  [[ "$1 $2" == 's3 cp' ]] || return 1
  echo upload >> "$sandbox/events"
  [[ "$scenario" != offline ]] || return 1
  cp "$3" "$sandbox/sent.tar.gz"
}
df() {
  if [[ "$scenario" == full ]]; then echo 0; else echo 2147483648; fi
}
export -f mountpoint systemctl aws df

run_backup() {
  : > "$sandbox/events"
  scenario=$1 bash "$sandbox/run.sh"
}
if run_backup full; then exit 1; fi
test ! -s "$sandbox/events"
if run_backup offline; then exit 1; fi
test "$(paste -sd, "$sandbox/events")" = "is-active,stop,show,start,upload"
test "$(find "$sandbox/pending" -name '*.tar.gz' | wc -l)" -eq 1
run_backup stopped
test "$(paste -sd, "$sandbox/events")" = "upload,is-active,upload"
test -z "$(ls -A "$sandbox/pending")"
tar -tzf "$sandbox/sent.tar.gz" ./world/level.dat
if tar -tzf "$sandbox/sent.tar.gz" | grep -q 'ignorar'; then exit 1; fi
echo "Backup local, retenção e reenvio verificados."
