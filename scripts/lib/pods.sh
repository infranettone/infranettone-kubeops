#!/usr/bin/env bash

debug_pod_menu() {
  local namespace="$1"
  local pod="$2"
  local action=""
  # shellcheck disable=SC2034 # Used indirectly via nameref in select_from_options.
  local -a actions=()

  while true; do
    echo
    echo "Depuración de pod: $namespace/$pod"
    actions=(
      "Ver describe del pod"
      "Ver eventos recientes del namespace"
      "Ver logs del pod"
      "Ver logs previos del pod (--previous)"
      "Elegir otro pod"
      "Elegir otro namespace"
      "Salir"
    )
    : "${actions[*]}"

    action="$(select_from_options "Acción: " actions)"
    echo

    case "$action" in
      "Ver describe del pod")
        kubectl describe pod "$pod" -n "$namespace" || echo "No se pudo obtener describe del pod."
        ;;
      "Ver eventos recientes del namespace")
        kubectl get events -n "$namespace" --sort-by=.metadata.creationTimestamp | tail -n 30 || echo "No se pudieron obtener eventos."
        ;;
      "Ver logs del pod")
        kubectl logs "$pod" -n "$namespace" --all-containers=true --tail=200 || echo "No se pudieron obtener logs actuales."
        ;;
      "Ver logs previos del pod (--previous)")
        kubectl logs "$pod" -n "$namespace" --all-containers=true --previous --tail=200 || echo "No se pudieron obtener logs previos."
        ;;
      "Elegir otro pod")
        return "$RETURN_CHANGE_POD"
        ;;
      "Elegir otro namespace")
        return "$RETURN_CHANGE_NAMESPACE"
        ;;
      "Salir")
        exit 0
        ;;
    esac
  done
}

choose_and_debug_pods() {
  local namespace=""
  local pod_line=""
  local pod=""
  local status=0
  local -a namespaces=()
  local -a pods=()

  while true; do
    load_namespaces namespaces
    namespaces+=("Salir")

    echo
    echo "Selecciona namespace:"
    namespace="$(select_from_options "Namespace: " namespaces)"
    if [[ "$namespace" == "Salir" ]]; then
      exit 0
    fi

    while true; do
      mapfile -t pods < <(kubectl get pods -n "$namespace" --no-headers -o custom-columns='NAME:.metadata.name,PHASE:.status.phase' | awk '$2 != "Running" && $2 != "Succeeded" {print $1 " [" $2 "]"}')

      if [[ ${#pods[@]} -eq 0 ]]; then
        mapfile -t pods < <(kubectl get pods -n "$namespace" --no-headers -o custom-columns='NAME:.metadata.name,PHASE:.status.phase' | awk '{print $1 " [" $2 "]"}')
      fi

      if [[ ${#pods[@]} -eq 0 ]]; then
        echo "No hay pods en namespace '$namespace'."
        break
      fi

      pods+=("Cambiar namespace" "Salir")

      echo
      echo "Selecciona pod (se priorizan estados no Running/Succeeded):"
      pod_line="$(select_from_options "Pod: " pods)"

      case "$pod_line" in
        "Cambiar namespace")
          break
          ;;
        "Salir")
          exit 0
          ;;
      esac

      pod="${pod_line%% *}"
      if debug_pod_menu "$namespace" "$pod"; then
        status=0
      else
        status=$?
      fi

      if [[ $status -eq $RETURN_CHANGE_NAMESPACE ]]; then
        break
      fi
    done
  done
}
