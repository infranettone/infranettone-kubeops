#!/usr/bin/env bash

cleanup_terminal_pods() {
  local namespace=""
  local succeeded_count=0
  local failed_count=0
  local total_count=0
  local scope_value=""

  echo
  echo "Limpieza de pods terminales (Succeeded/Failed)."
  echo "Esto ayuda a liberar espacio de objetos ya finalizados."

  scope_value="$(choose_scope "Selecciona el alcance de la limpieza:" "Selecciona namespace para limpiar:")"
  case "$scope_value" in
    "back")
      return 0
      ;;
    "all")
      succeeded_count="$(kubectl get pods -A --field-selector=status.phase=Succeeded --no-headers 2>/dev/null | wc -l | tr -d ' ')"
      failed_count="$(kubectl get pods -A --field-selector=status.phase=Failed --no-headers 2>/dev/null | wc -l | tr -d ' ')"
      total_count=$((succeeded_count + failed_count))
      echo
      echo "Se van a borrar $total_count pods terminales en todos los namespaces:"
      echo "- Succeeded: $succeeded_count"
      echo "- Failed: $failed_count"
      ;;
    *)
      namespace="$scope_value"
      succeeded_count="$(kubectl get pods -n "$namespace" --field-selector=status.phase=Succeeded --no-headers 2>/dev/null | wc -l | tr -d ' ')"
      failed_count="$(kubectl get pods -n "$namespace" --field-selector=status.phase=Failed --no-headers 2>/dev/null | wc -l | tr -d ' ')"
      total_count=$((succeeded_count + failed_count))
      echo
      echo "Se van a borrar $total_count pods terminales en namespace '$namespace':"
      echo "- Succeeded: $succeeded_count"
      echo "- Failed: $failed_count"
      ;;
  esac

  if [[ $total_count -eq 0 ]]; then
    echo "No hay pods terminales para borrar."
    return 0
  fi

  echo
  if confirm_action "Sí, borrar" "No, cancelar"; then
    if [[ "$scope_value" == "all" ]]; then
      kubectl delete pods -A --field-selector=status.phase=Succeeded --ignore-not-found
      kubectl delete pods -A --field-selector=status.phase=Failed --ignore-not-found
    else
      kubectl delete pods -n "$namespace" --field-selector=status.phase=Succeeded --ignore-not-found
      kubectl delete pods -n "$namespace" --field-selector=status.phase=Failed --ignore-not-found
    fi
    echo "Limpieza completada."
  else
    echo "Limpieza cancelada."
  fi
}

cleanup_terminating_pods_force() {
  local namespace=""
  local total_count=0
  local line=""
  local ns=""
  local pod=""
  local scope_value=""
  local -a terminating_pods=()

  echo
  echo "Borrado forzoso de pods en Terminating."
  echo "Usa --force --grace-period=0. Puede cortar cierres limpios de aplicaciones."

  scope_value="$(choose_scope "Selecciona el alcance del borrado forzoso:" "Selecciona namespace para limpiar Terminating:")"
  case "$scope_value" in
    "back")
      return 0
      ;;
    "all")
      mapfile -t terminating_pods < <(kubectl get pods -A --no-headers -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,DELETING:.metadata.deletionTimestamp' | awk '$3 != "<none>" {print $1 " " $2}')
      total_count=${#terminating_pods[@]}
      echo
      echo "Se van a borrar forzosamente $total_count pods en Terminating en todos los namespaces."
      ;;
    *)
      namespace="$scope_value"
      mapfile -t terminating_pods < <(kubectl get pods -n "$namespace" --no-headers -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,DELETING:.metadata.deletionTimestamp' | awk '$3 != "<none>" {print $1 " " $2}')
      total_count=${#terminating_pods[@]}
      echo
      echo "Se van a borrar forzosamente $total_count pods en Terminating en namespace '$namespace'."
      ;;
  esac

  if [[ $total_count -eq 0 ]]; then
    echo "No hay pods en Terminating para borrar."
    return 0
  fi

  echo
  if confirm_action "Sí, borrar forzosamente" "No, cancelar"; then
    for line in "${terminating_pods[@]}"; do
      ns="${line%% *}"
      pod="${line#* }"
      kubectl delete pod "$pod" -n "$ns" --force --grace-period=0 --ignore-not-found
    done
    echo "Borrado forzoso completado."
  else
    echo "Borrado forzoso cancelado."
  fi
}

cleanup_unused_replicasets() {
  local namespace=""
  local total_count=0
  local line=""
  local ns=""
  local rs=""
  local scope_value=""
  local -a unused_rs=()

  echo
  echo "Limpieza de ReplicaSets antiguos sin uso (0/0/0)."
  echo "Se borran ReplicaSets con spec/status en 0 replicas."

  scope_value="$(choose_scope "Selecciona el alcance de la limpieza:" "Selecciona namespace para limpiar ReplicaSets:")"
  case "$scope_value" in
    "back")
      return 0
      ;;
    "all")
      mapfile -t unused_rs < <(kubectl get rs -A --no-headers -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,DESIRED:.spec.replicas,CURRENT:.status.replicas,READY:.status.readyReplicas' | awk '($3+0)==0 && ($4+0)==0 && ($5+0)==0 {print $1 " " $2}')
      total_count=${#unused_rs[@]}
      echo
      echo "Se van a borrar $total_count ReplicaSets sin uso en todos los namespaces."
      ;;
    *)
      namespace="$scope_value"
      mapfile -t unused_rs < <(kubectl get rs -n "$namespace" --no-headers -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,DESIRED:.spec.replicas,CURRENT:.status.replicas,READY:.status.readyReplicas' | awk '($3+0)==0 && ($4+0)==0 && ($5+0)==0 {print $1 " " $2}')
      total_count=${#unused_rs[@]}
      echo
      echo "Se van a borrar $total_count ReplicaSets sin uso en namespace '$namespace'."
      ;;
  esac

  if [[ $total_count -eq 0 ]]; then
    echo "No hay ReplicaSets 0/0/0 para borrar."
    return 0
  fi

  echo
  if confirm_action "Sí, borrar ReplicaSets" "No, cancelar"; then
    for line in "${unused_rs[@]}"; do
      ns="${line%% *}"
      rs="${line#* }"
      kubectl delete rs "$rs" -n "$ns" --ignore-not-found
    done
    echo "Limpieza de ReplicaSets completada."
  else
    echo "Limpieza de ReplicaSets cancelada."
  fi
}
