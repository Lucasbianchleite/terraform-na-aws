#!/bin/bash
set -euo pipefail

# Em instâncias Nitro, /dev/sdf pode aparecer como qualquer disco NVMe.
volume=${1:?Informe o ID do volume EBS}
[[ "$volume" =~ ^vol-[a-f0-9]+$ ]] || exit 1
serial=${volume/-/}
disk=$(lsblk -dnpo NAME,SERIAL | awk -v id="$serial" '$2 == id {print $1}')
if [[ ! -b "$disk" ]]; then
  echo "Aguardando o volume $volume" >&2
  exit 1
fi

target=/srv/minecraft
mkdir -p "$target"
if mountpoint -q "$target"; then
  [[ "$(findmnt -n -o SOURCE --target "$target")" == "$disk" ]] || exit 1
else
  # Recuse discos particionados, ocupados ou com assinaturas inesperadas.
  layout=$(lsblk -nrpo TYPE,MOUNTPOINT "$disk")
  [[ "$layout" =~ ^disk[[:space:]]*$ ]] || exit 1
  signatures=$(wipefs --noheadings --output TYPE "$disk" | awk 'NF {print $1}')
  if [[ -z "$signatures" ]]; then
    # Um volume novo deste projeto é vazio. Nunca force uma reformatação.
    cmp -n 1048576 "$disk" /dev/zero
    mkfs.xfs "$disk"
  elif [[ "$signatures" != xfs ]]; then
    echo "Assinatura inesperada em $volume. Montagem cancelada." >&2
    exit 1
  fi
  mount -t xfs "$disk" "$target"
fi
mountpoint -q "$target"
xfs_growfs "$target"
install -d -m 0750 -o minecraft -g minecraft "$target/server"
chown -R minecraft:minecraft "$target/server"
install -d -m 0700 -o root -g root "$target/pending"
