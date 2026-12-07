#!/usr/bin/env bash
# Offline preflight only. Never launches an agent or mounts host credentials.
set -euo pipefail

store=$(realpath "${1:?usage: bash scripts/m08_isolation_probe.sh EXPERIMENT_DIRECTORY}")
control=$(mktemp -d "$store/offline-probe.XXXXXXXX")

for arm in A B; do
  config="$control/$arm"
  mkdir -p "$config/opencode/agents"
  # Verify the input package itself; the base files are read-only in this probe.
  (cd "$store/arm-$arm"; sha256sum -c SHA256SUMS)
  cat > "$config/opencode/opencode.jsonc" <<'JSON'
{
  "default_agent": "trial-lead",
  "permissions": [
    {"action":"*","resource":"*","effect":"deny"},
    {"action":"read","resource":"*","effect":"allow"},
    {"action":"glob","resource":"*","effect":"allow"},
    {"action":"grep","resource":"*","effect":"allow"}
  ]
}
JSON
  cat > "$config/opencode/agents/trial-lead.md" <<'PROFILE'
---
description: "Preflight lead; no experiment execution."
mode: primary
model: "openai/gpt-6.2-sol"
---
Do not run a session with this diagnostic profile.
PROFILE
  if [[ $arm = B ]]; then
    sed -i '/^model:/a permissions: [{"action":"subagent","resource":"trial-architect","effect":"allow"},{"action":"subagent","resource":"trial-qa","effect":"allow"}]' "$config/opencode/agents/trial-lead.md"
    for entry in 'trial-architect openai/gpt-6.2-astra' 'trial-qa opencode-go/minimax-m4'; do
      read -r name model <<< "$entry"
      cat > "$config/opencode/agents/$name.md" <<PROFILE
---
description: "Read-only preflight specialist."
mode: subagent
model: "$model"
---
Do not run a session with this diagnostic profile.
PROFILE
    done
  fi
done

printf '%s\n' synthetic > "$control/canary.txt"
for arm in A B; do
  other=A
  [[ $arm = A ]] && other=B
  bwrap --unshare-all --clearenv \
    --setenv HOME /home/isolated --setenv XDG_CONFIG_HOME /cfg \
    --setenv PATH /usr/bin:/bin --setenv TERM dumb \
    --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib64 /lib64 \
    --proc /proc --dev /dev --tmpfs /tmp --dir /home --dir /home/isolated \
    --bind "$control/$arm" /cfg \
    --ro-bind "$control/$arm/opencode/opencode.jsonc" /cfg/opencode/opencode.jsonc \
    --ro-bind "$control/$arm/opencode/agents" /cfg/opencode/agents \
    --ro-bind "$store/arm-$arm" /task --chdir /task \
    /bin/sh -eu -c '
      test -r /task/TASK.md
      test ! -e "$1"
      test ! -e "$2"
      test ! -e "${HOME}/.local/share/opencode/opencode.db"
      /usr/bin/opencode debug config --standalone
      /usr/bin/opencode debug agents --standalone
      /usr/bin/opencode debug paths
    ' sh "$store/arm-$other/TASK.md" "$control/canary.txt" \
    > "$control/arm-$arm.log" 2>&1
done

printf 'Diagnostic output (no arm executed): %s\n' "$control"
