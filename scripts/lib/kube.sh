#!/usr/bin/env bash

check_kubeconfig_dir() {
  [[ -n "${KUBECONFIG_DIR:-}" ]] || die "KUBECONFIG_DIR no está configurado."
  [[ -d "$KUBECONFIG_DIR" ]] || die "No existe el directorio: $KUBECONFIG_DIR"
}

load_namespaces() {
  # shellcheck disable=SC2034 # Used indirectly via nameref assignment target.
  local -n output_ref="$1"
  mapfile -t output_ref < <(kubectl get ns -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort)
  : "${output_ref[*]-}"
}

choose_scope() {
  local title="$1"
  local namespace_label="$2"
  local scope_choice=""
  local selected_namespace=""
  # shellcheck disable=SC2034 # Used indirectly via nameref in select_from_options.
  local -a scopes=()
  local -a namespaces=()

  echo
  echo "$title"

  scopes=("Todos los namespaces" "Un namespace concreto" "Volver")
  : "${scopes[*]}"
  scope_choice="$(select_from_options "Alcance: " scopes)"

  case "$scope_choice" in
    "Todos los namespaces")
      printf "%s\n" "all"
      return 0
      ;;
    "Un namespace concreto")
      load_namespaces namespaces
      namespaces+=("Volver")
      echo
      echo "$namespace_label"
      selected_namespace="$(select_from_options "Namespace: " namespaces)"
      if [[ "$selected_namespace" == "Volver" ]]; then
        printf "%s\n" "back"
      else
        printf "%s\n" "$selected_namespace"
      fi
      return 0
      ;;
    "Volver")
      printf "%s\n" "back"
      return 0
      ;;
  esac
}

load_kube_files() {
  # shellcheck disable=SC2034 # Used indirectly via nameref assignment target.
  local -n files_ref="$1"
  mapfile -t files_ref < <(find "$KUBECONFIG_DIR" -maxdepth 1 -type f | sort)
  : "${files_ref[*]-}"
  [[ ${#files_ref[@]} -gt 0 ]] || die "No se encontraron ficheros en: $KUBECONFIG_DIR"
}

choose_kubeconfig() {
  local selected=""
  local -a kube_files=()

  load_kube_files kube_files
  kube_files+=("Salir")

  echo "Selecciona el fichero kubeconfig a usar:"
  selected="$(select_from_options "Kubeconfig (Ctrl+C para salir): " kube_files)"
  [[ "$selected" == "Salir" ]] && exit 0

  export KUBECONFIG="$selected"
  echo "Usando kubeconfig: $KUBECONFIG"
}
