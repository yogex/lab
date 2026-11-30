#!/usr/bin/env bash
# Print one config value. Usage: cfg.sh '<jq path>'
source "$(dirname "$0")/lib.sh"; cfg "${1:?jq path}"
