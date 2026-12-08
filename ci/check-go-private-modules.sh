#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"

for workflow in .github/workflows/tool-gate.yml .github/workflows/tool-nightly.yml; do
  file="$root/$workflow"
  [ -f "$file" ] || { printf 'missing workflow: %s\n' "$workflow" >&2; exit 1; }

  for want in \
    '      go-private-modules:' \
    '      go-private-ssh-key:' \
    'GO_PRIVATE: ${{ inputs.go-private-modules }}' \
    'SSH_KEY: ${{ secrets.go-private-ssh-key }}' \
    "inputs.ci-image-dir == '' && inputs.go-private-modules != ''" \
    "inputs.ci-image-dir != '' && inputs.go-private-modules != ''" \
    'StrictHostKeyChecking=yes' \
    'GIT_CONFIG_VALUE_0=https://github.com/' \
    '[[ "$GO_PRIVATE" =~ ^[A-Za-z0-9._/*,-]+$ ]]' \
    'rm -rf -- "$RUNNER_TEMP/go-private-ssh"'; do
    grep -Fq -- "$want" "$file" || {
      printf '%s is missing the private-module contract line: %s\n' "$workflow" "$want" >&2
      exit 1
    }
  done

  # The key must never reach the log or the workspace.
  if grep -Eq 'echo "?\$SSH_KEY|SSH_KEY.*GITHUB_(ENV|OUTPUT)|GITHUB_WORKSPACE.*key' "$file"; then
    printf '%s may expose the deploy key\n' "$workflow" >&2
    exit 1
  fi

  setup_line="$(awk '/name: Configure private Go modules$/ { print NR; exit }' "$file")"
  ci_line="$(awk '/Run \.\/bin\/ci (gate|nightly) on the exact SHA$/ { print NR; exit }' "$file")"
  [ -n "$setup_line" ] && [ -n "$ci_line" ] && [ "$setup_line" -lt "$ci_line" ] || {
    printf '%s configures private modules after its CI command\n' "$workflow" >&2
    exit 1
  }
done

# The pattern check must refuse a value that smuggles another line into GITHUB_ENV.
valid() { [[ "$1" =~ ^[A-Za-z0-9._/*,-]+$ ]]; }
valid 'github.com/owner/module' || { echo 'pattern check refuses a valid pattern' >&2; exit 1; }
if valid $'github.com/x\nLD_PRELOAD=/tmp/x'; then
  echo 'pattern check accepts a multi-line value' >&2
  exit 1
fi

printf 'go-private-modules workflow contract passed\n'
