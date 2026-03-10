#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/scripts/lib/constants.sh"
source "$SCRIPT_DIR/scripts/lib/common.sh"
source "$SCRIPT_DIR/scripts/lib/ui.sh"
source "$SCRIPT_DIR/scripts/lib/config.sh"
source "$SCRIPT_DIR/scripts/lib/kube.sh"
source "$SCRIPT_DIR/scripts/lib/pods.sh"
source "$SCRIPT_DIR/scripts/lib/cleanup.sh"
source "$SCRIPT_DIR/scripts/lib/quality.sh"
source "$SCRIPT_DIR/scripts/lib/menu.sh"

case "${1:-}" in
  quality | local-quality)
    shift
    run_local_quality "$@"
    ;;
  "")
    main "$@"
    ;;
  *)
    die "Comando no soportado: $1. Usa: $0 [quality|local-quality]"
    ;;
esac
