#!/usr/bin/env bash

main_menu() {
  local action=""
  # shellcheck disable=SC2034 # Used indirectly via nameref in select_from_options.
  local -a actions=()

  while true; do
    echo
    actions=(
      "Depurar pods"
      "Limpiar pods antiguos (terminales)"
      "Forzar borrado de pods en Terminating"
      "Limpiar ReplicaSets antiguos sin uso (0/0/0)"
      "Ejecutar quality local (shellcheck + shfmt)"
      "Ver pods de todos los namespaces"
      "Salir"
    )
    : "${actions[*]}"

    action="$(select_from_options "Acción principal: " actions)"
    echo

    case "$action" in
      "Depurar pods")
        choose_and_debug_pods
        ;;
      "Limpiar pods antiguos (terminales)")
        cleanup_terminal_pods
        ;;
      "Forzar borrado de pods en Terminating")
        cleanup_terminating_pods_force
        ;;
      "Limpiar ReplicaSets antiguos sin uso (0/0/0)")
        cleanup_unused_replicasets
        ;;
      "Ejecutar quality local (shellcheck + shfmt)")
        run_local_quality
        ;;
      "Ver pods de todos los namespaces")
        kubectl get pods -A
        ;;
      "Salir")
        exit 0
        ;;
    esac
  done
}

main() {
  require_command kubectl
  configure_kubeconfig_dir
  check_kubeconfig_dir
  choose_kubeconfig
  kubectl get pods -A
  main_menu
}
