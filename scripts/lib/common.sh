#!/usr/bin/env bash

die() {
  echo "$*" >&2
  exit 1
}

require_command() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "No se encontró el comando requerido: $cmd"
}
