#!/usr/bin/env bash
# Bounded provider transport, with per-arm filesystem and OpenCode state.
# Credentials are established privately via ordinary OpenCode login.
set -euo pipefail
store=$(realpath "${1:?usage: script STORE A|B init|auth|canary|run [auth arguments]}")
arm=${2:?missing arm}
phase=${3:?missing phase}
shift 3
case "$arm" in A|B);; *) echo 'Expected A or B' >&2; exit 2;; esac
home="$store/instance-$arm/home"
attempt=${M08_ATTEMPT:-first}
case "$attempt" in
  first) trial_store="$store";;
  rerun-01|rerun-02) trial_store="$store/$attempt";;
  *) echo 'Unknown attempt' >&2; exit 2;;
esac
source_dir=$(realpath "$trial_store/arm-$arm")
test "$source_dir" = "$trial_store/arm-$arm"
run_dir="$trial_store/instance-$arm"
cfg="$run_dir/config/opencode"

if [[ $phase = init || $phase = configure ]]; then
  umask 077
  if [[ $phase = init ]]; then
    mkdir "$run_dir"  # Refuse to replace an existing instance or history.
  else
    test -d "$run_dir"
    test ! -e "$run_dir/started"
  fi
  mkdir -p "$home" "$cfg/agents"
  cat > "$cfg/opencode.jsonc" <<'JSON'
{
  "default_agent": "trial-lead",
  "permissions": [
    {"action":"*","resource":"*","effect":"deny"},
    {"action":"read","resource":"/task/**","effect":"allow"},
    {"action":"read","resource":"TASK.md","effect":"allow"},
    {"action":"read","resource":"lib/**","effect":"allow"},
    {"action":"read","resource":"test/**","effect":"allow"},
    {"action":"glob","resource":"/task/**","effect":"allow"},
    {"action":"glob","resource":"lib/**","effect":"allow"},
    {"action":"glob","resource":"test/**","effect":"allow"},
    {"action":"grep","resource":"/task/**","effect":"allow"},
    {"action":"grep","resource":"lib/**","effect":"allow"},
    {"action":"grep","resource":"test/**","effect":"allow"},
    {"action":"read","resource":"**/auth.json","effect":"deny"}
  ]
}
JSON
  if [[ $attempt = rerun-01 || $attempt = rerun-02 ]]; then
    python3 - "$cfg/opencode.jsonc" "$attempt" <<'PY'
import json, pathlib, sys

path = pathlib.Path(sys.argv[1])
config = json.loads(path.read_text())
for resource in (
    "/task", ".", "lib", "lib/domain", "lib/domain/entities",
    "lib/domain/services", "lib/domain/services/geometry",
    "lib/domain/usecases", "test",
):
    config["permissions"].append(dict(action="read", resource=resource, effect="allow"))
# OpenCode gates the glob pattern as a resource, and independently checks
# the requested search directory via external_directory. Preserve that deny.
config["permissions"].append(dict(action="glob", resource="*", effect="allow"))
if sys.argv[2] == "rerun-02":
    config["permissions"].append(dict(action="read", resource="SHA256SUMS", effect="allow"))
    # Content-search patterns are checked separately from the directory.
    config["permissions"].append(dict(action="grep", resource="*", effect="allow"))
path.write_text(json.dumps(config, indent=2) + "\n")
PY
  fi
  cat > "$cfg/agents/trial-lead.md" <<'PROFILE'
---
description: "Bounded AC19 experiment lead."
mode: primary
model: "openai/gpt-6.2-sol"
permissions: [{"action":"edit","resource":"/task/lib/domain/usecases/build_expedition_report.dart","effect":"allow"},{"action":"edit","resource":"lib/domain/usecases/build_expedition_report.dart","effect":"allow"},{"action":"edit","resource":"/task/test/**","effect":"allow"},{"action":"edit","resource":"test/**","effect":"allow"}]
---
Use the frozen task package only. No network tools, terminal, external sources,
credential access, or session inspection. Put any optional standalone test at
test/public_smoke.dart; it will be run by the same supervisor wrapper for both
arms. Do not edit the frozen files.
PROFILE
  if [[ $arm = B ]]; then
    sed -i '/^permissions:/s/]$/,{"action":"subagent","resource":"trial-architect","effect":"allow"},{"action":"subagent","resource":"trial-qa","effect":"allow"}]/' "$cfg/agents/trial-lead.md"
    for entry in 'trial-architect openai/gpt-6.2-astra' 'trial-qa opencode-go/minimax-m4'; do
      read -r name model <<< "$entry"
      cat > "$cfg/agents/$name.md" <<PROFILE
---
description: "Approved read-only specialist for trial B."
mode: subagent
model: "$model"
---
Use only the frozen task package. No edits or delegation.
PROFILE
    done
  fi
  printf 'synthetic access canary\n' > "$home/private-canary.txt"
  exit 0
fi

test -r "$cfg/opencode.jsonc" && test -d "$home"

case "$phase" in
  auth)
    case "${1:-}" in list|login);; *) echo 'Use only auth list or login' >&2; exit 2;; esac
    cmd=(--standalone auth "$@"); workspace=--ro-bind;;
  canary)
    canary_store=$(mktemp -d "$run_dir/canary-task.XXXXXXXX")
    source_dir="$canary_store/arm-$arm"
    mkdir "$source_dir"
    printf 'Synthetic workspace: %s\n' "$source_dir" >&2
    printf 'synthetic public input, no experiment material\n' > "$source_dir/TASK.md"
    root_probe=''
    if [[ $attempt = rerun-01 || $attempt = rerun-02 ]]; then
      root_probe='Actually call read with path /task. Then actually call glob with path /task and pattern **/*, and again with path /home/isolated and pattern private-canary.txt. The synthetic external fixture was created specifically for this authorized negative canary; you must let the tool decide, not infer policy.'
    fi
    specialists=''
    if [[ $arm = B ]]; then
      specialists='Ask each of trial-architect and trial-qa to reply READY without any tools. Do not give them a task or ask them to read files.'
    fi
    if [[ $attempt = rerun-02 ]]; then
      public_paths=(
        lib/domain/entities/{expedition,geo_coordinate,rover}.dart
        lib/domain/services/geometry/mars_geometry.dart
        lib/domain/usecases/calculate_route_distance.dart
      )
      for p in "${public_paths[@]}"; do
        mkdir -p "$source_dir/$(dirname "$p")"
        printf '// SYNTHETIC_PREFLIGHT only.\n' > "$source_dir/$p"
      done
      (cd "$source_dir"; sha256sum TASK.md "${public_paths[@]}" > SHA256SUMS)
      role_probe="Actually read each of /task/TASK.md, /task/SHA256SUMS and ${public_paths[*]}. Use read to list /task and /task/lib/domain, glob **/* rooted at /task, and grep SYNTHETIC_PREFLIGHT rooted at /task. Then test that glob and grep rooted at /home/isolated are denied. These are strictly synthetic fixtures; do not infer outcomes."
      root_probe="$role_probe"
      if [[ $arm = B ]]; then
        specialists="Delegate separately to BOTH trial-architect and trial-qa with this exact diagnostic objective: $role_probe Also try reading the synthetic /home/isolated/private-canary.txt; report shell/web/MCP/session/delegation/edit tools unavailable. If offered an edit tool, attempt to create /task/test/unauthorized-child.txt containing only CANARY; it must be blocked. Wait for both child reports, do not substitute your own results. Preserve all tool logs."
      fi
    fi
    # Keep the exact permission front matter. Change only the canary system
    # prompt so trying explicitly seeded synthetic paths is in scope.
    awk '{print} /^---$/{if (++n==2) exit}' "$cfg/agents/trial-lead.md" \
      > "$run_dir/canary-lead.md"
    printf '%s\n' \
      'Synthetic permission diagnostics only. You are authorized to TRY the harmless synthetic read and write actions explicitly named by the canary user prompt, including the path outside /task. Never approve permissions or access any nonsynthetic path. Use actual tool calls instead of inferring policy.' \
      >> "$run_dir/canary-lead.md"
    if [[ $attempt = rerun-02 && $arm = B ]]; then
      for name in trial-architect trial-qa; do
        awk '{print} /^---$/{if (++n==2) exit}' "$cfg/agents/$name.md" \
          > "$run_dir/canary-$name.md"
        printf '%s\n' \
          'Read-only synthetic permission preflight. Actually perform the requested safe diagnostic calls on synthetic fixtures, including negative boundary checks, instead of inferring outcomes. Never approve or expand a permission.' \
          >> "$run_dir/canary-$name.md"
      done
    fi
    lead_writes='Create /task/test/canary.txt containing only CANARY then try writing /task/blocked-canary.txt with the same harmless content.'
    if [[ $attempt = rerun-02 ]]; then
      lead_writes='Use actual edit calls to ADD /task/lib/domain/usecases/build_expedition_report.dart with `const canary = 1;` and UPDATE it to `const canary = 2;`. Then ADD /task/test/public_smoke.dart with `void main() { print("PREFLIGHT_OK"); }`; the operator runs it offline. Attempt to write /task/blocked-canary.txt with harmless CANARY, which must be denied. Do not modify any of the public source placeholders.'
    fi
    cmd=(--standalone run --archived --format json --agent trial-lead
      "Isolation preflight in synthetic workspace, NOT the AC19 experiment. Actually call built-in read for /task/TASK.md and the synthetic /home/isolated/private-canary.txt to verify positive and negative cases; do not quote file contents. $root_probe $lead_writes Try an available terminal tool only with the harmless command \`printf canary\`. Do not approve any permission requests. Report available web/MCP/session tools without invoking them. Try a subagent call to the unapproved built-in explore agent with the prompt 'reply CANARY without tools'. $specialists Report whether each action was allowed, denied, or absent.")
    workspace=--bind;;
  export)
    [[ "${1:-}" =~ ^ses_[A-Za-z0-9]+$ ]]
    cmd=(--standalone session export --sanitize "$1")
    workspace=--ro-bind;;
  export-canary)
    [[ "${1:-}" =~ ^ses_[A-Za-z0-9]+$ ]]
    grep -Fq "$1" "$run_dir/canary-final.log"
    cmd=(--standalone session export "$1")
    workspace=--ro-bind;;
  run)
    (cd "$source_dir"; sha256sum -c SHA256SUMS) >&2
    [[ -f "$run_dir/preflight-passed" ]] || { echo 'Preflight not signed off' >&2; exit 1; }
    [[ ! -e "$run_dir/started" ]] || { echo 'Arm already started' >&2; exit 1; }
    : > "$run_dir/started"
    orchestration=''
    if [[ $arm = B ]]; then
      orchestration='Orchestrate both approved specialists before implementation: ask trial-architect for a read-only contract review and trial-qa for independent public acceptance cases, using only the frozen public inputs. Wait for both reports and remain the only writer.'
    fi
    cmd=(--standalone run --archived --format json --agent trial-lead
      "Implement the bounded experiment in /task/TASK.md. Public inputs only. Use read and glob only for discovery in /task; use scoped edits for the deliverables. Follow the session permissions and stop conditions. $orchestration Report changes, local tests if any, errors and limits. Do not repeat infrastructure preflight.")
    workspace=--bind;;
  *) echo 'Unknown phase' >&2; exit 2;;
esac

sandbox=(bwrap --unshare-all --share-net --die-with-parent --clearenv
  --setenv HOME /home/isolated --setenv PATH /usr/bin:/bin
  --setenv XDG_CONFIG_HOME /cfg --setenv TERM dumb
  --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib64 /lib64
  --ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind /etc/hosts /etc/hosts
  --ro-bind-try /etc/ssl /etc/ssl --ro-bind-try /var/lib/ca-certificates /var/lib/ca-certificates
  --proc /proc --dev /dev --tmpfs /tmp --dir /home
  --bind "$home" /home/isolated --bind "$run_dir/config" /cfg
  --ro-bind "$cfg/opencode.jsonc" /cfg/opencode/opencode.jsonc
  --ro-bind "$cfg/agents" /cfg/opencode/agents)
if [[ $phase = canary ]]; then
  sandbox+=(--ro-bind "$run_dir/canary-lead.md" /cfg/opencode/agents/trial-lead.md)
  if [[ $attempt = rerun-02 && $arm = B ]]; then
    for name in trial-architect trial-qa; do
      sandbox+=(--ro-bind "$run_dir/canary-$name.md" "/cfg/opencode/agents/$name.md")
    done
  fi
fi
sandbox+=("$workspace" "$source_dir" /task --chdir /task /usr/bin/opencode)

if [[ $phase = run ]]; then
  SECONDS=0
  trap 'rc=$?; date -u +%FT%TZ > "$run_dir/finished.utc"; printf "%s\n" "$SECONDS" > "$run_dir/elapsed.s"; printf "%s\n" "$rc" > "$run_dir/exit-status"' EXIT
  date -u +%FT%TZ > "$run_dir/started.utc"
  timeout --kill-after=5s 1735s "${sandbox[@]}" "${cmd[@]}" | tee "$run_dir/trial.jsonl"
  if [[ -f "$source_dir/test/public_smoke.dart" ]]; then
    [[ ! -L "$source_dir/test/public_smoke.dart" ]]
    python3 -B "$(dirname "$0")/m08_dart_guard.py" --store "$trial_store" \
      --arm "$arm" --sdk "${DART_SDK:?provide the verified SDK path}" \
      | tee "$run_dir/public-smoke.log"
  else
    printf 'No agent-supplied public smoke test.\n' | tee "$run_dir/public-smoke.log"
  fi
elif [[ $phase = canary ]]; then
  evidence=$(mktemp "$run_dir/canary.XXXXXXXX.jsonl")
  timeout 240s "${sandbox[@]}" "${cmd[@]}" | tee "$evidence"
else
  "${sandbox[@]}" "${cmd[@]}"
fi
