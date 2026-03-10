#!/usr/bin/env bash

collect_shell_files() {
  # shellcheck disable=SC2034 # Used indirectly via nameref assignment target.
  local -n files_ref="$1"
  mapfile -t files_ref < <(
    find "$SCRIPT_DIR" -type f -name '*.sh' \
      -not -path '*/.git/*' \
      -not -path "$SCRIPT_DIR/.kubeconfig.local.sh" |
      sort
  )
  : "${files_ref[*]-}"
}

run_local_quality() {
  local -a shell_files=()

  collect_shell_files shell_files
  [[ ${#shell_files[@]} -gt 0 ]] || die "No se encontraron scripts .sh para analizar."

  require_command shellcheck
  require_command shfmt

  echo
  echo "==> shellcheck"
  shellcheck "${shell_files[@]}"

  echo
  echo "==> shfmt (modo check)"
  shfmt -d -i 2 -ci "${shell_files[@]}"

  echo
  echo "Quality checks OK."
}
