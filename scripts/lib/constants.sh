#!/usr/bin/env bash

# shellcheck disable=SC2034 # Constants consumed by sourced scripts.
readonly DEFAULT_KUBECONFIG_DIR="${HOME}/.kube"
readonly LOCAL_KUBECONFIG_CONFIG_FILE="$SCRIPT_DIR/.kubeconfig.local.sh"
readonly RETURN_CHANGE_POD=10
readonly RETURN_CHANGE_NAMESPACE=20
