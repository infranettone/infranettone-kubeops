#!/usr/bin/env bash

load_local_kubeconfig_dir() {
  local raw_value=""

  if [[ -f "$LOCAL_KUBECONFIG_CONFIG_FILE" ]]; then
    IFS= read -r raw_value <"$LOCAL_KUBECONFIG_CONFIG_FILE" || true

    # Compatibilidad con formato legado: KUBECONFIG_DIR="..."
    if [[ "$raw_value" == KUBECONFIG_DIR=* ]]; then
      raw_value="${raw_value#KUBECONFIG_DIR=}"
      raw_value="${raw_value#\"}"
      raw_value="${raw_value%\"}"
    fi

    if [[ -n "$raw_value" ]]; then
      KUBECONFIG_DIR="$raw_value"
      export KUBECONFIG_DIR
    fi
  fi
}

persist_local_kubeconfig_dir() {
  local kubeconfig_dir="$1"

  # Guarda solo el valor, con permisos 600 (vía umask 077) para evitar exposición accidental.
  (
    umask 077
    printf '%s\n' "$kubeconfig_dir" >"$LOCAL_KUBECONFIG_CONFIG_FILE"
  )
}

configure_kubeconfig_dir() {
  local choice=""
  local custom_dir=""
  # shellcheck disable=SC2034 # Used indirectly via nameref in select_from_options.
  local -a choices=()

  load_local_kubeconfig_dir
  if [[ -n "${KUBECONFIG_DIR:-}" ]]; then
    return 0
  fi

  echo "No hay KUBECONFIG_DIR configurado."
  choices=(
    "Usar ruta por defecto (~/.kube)"
    "Configurar ruta personalizada"
    "Salir"
  )
  : "${choices[*]}"
  choice="$(select_from_options "Elige una opción: " choices)"

  case "$choice" in
    "Usar ruta por defecto (~/.kube)")
      KUBECONFIG_DIR="$DEFAULT_KUBECONFIG_DIR"
      export KUBECONFIG_DIR
      ;;
    "Configurar ruta personalizada")
      while true; do
        read -r -p "Introduce el directorio de kubeconfigs: " custom_dir
        custom_dir="${custom_dir/#\~/$HOME}"

        if [[ -z "$custom_dir" ]]; then
          echo "La ruta no puede estar vacía."
          continue
        fi

        if [[ ! -d "$custom_dir" ]]; then
          echo "No existe el directorio: $custom_dir"
          continue
        fi

        KUBECONFIG_DIR="$custom_dir"
        export KUBECONFIG_DIR
        persist_local_kubeconfig_dir "$custom_dir"
        echo "Configuración guardada en: $LOCAL_KUBECONFIG_CONFIG_FILE"
        break
      done
      ;;
    "Salir")
      exit 0
      ;;
  esac
}
