#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
ICON="${PLUGIN_DIR}/assets/icon.png"

# first invocation reads stdin, delayed re-entry inherits env
if [[ -z "${NOTIFY_SESSION:-}" ]]; then
  PAYLOAD=$(cat)
  NOTIFY_SESSION=$(echo "$PAYLOAD" | jq -r '.session_id // empty')
  NOTIFY_CWD=$(echo "$PAYLOAD" | jq -r '.cwd // empty')
  export NOTIFY_SESSION NOTIFY_CWD
fi

LOCK="/tmp/claude-notify-${NOTIFY_SESSION}.pid"

resolve_terminal_bundle() {
  [[ -n "${__CFBundleIdentifier:-}" ]] && echo "$__CFBundleIdentifier" && return

  local p=$PPID bid
  while [[ -n "$p" && "$p" != "0" && "$p" != "1" ]]; do
    bid=$(lsappinfo info -only bundleid -app "$p" 2>/dev/null \
      | sed -n 's/^"CFBundleIdentifier"="\(.*\)"$/\1/p')
    [[ -n "$bid" ]] && echo "$bid" && return
    p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
  done
}

dismiss() {
  if [[ -f "$LOCK" ]]; then
    kill "$(cat "$LOCK")" 2>/dev/null || true
    rm -f "$LOCK"
  fi
  if [[ "$(uname -s)" == "Darwin" ]] && command -v terminal-notifier &>/dev/null; then
    terminal-notifier -remove "${NOTIFY_SESSION}" &>/dev/null || true
  fi
}

send() {
  local title="$1" body="$2"

  case "$(uname -s)" in
    Darwin)
      local bundle
      bundle=$(resolve_terminal_bundle)
      local cmd=(terminal-notifier -title "$title" -message "$body")
      [[ -n "${NOTIFY_CWD:-}" ]]     && cmd+=(-subtitle "$(basename "$NOTIFY_CWD")")
      [[ -n "${NOTIFY_SESSION:-}" ]]  && cmd+=(-group "$NOTIFY_SESSION")
      [[ -n "${bundle:-}" ]]          && cmd+=(-activate "$bundle")
      [[ -f "$ICON" ]]               && cmd+=(-contentImage "$ICON")
      "${cmd[@]}" &>/dev/null || true
      ;;
    Linux)
      local cmd=(notify-send "$title" "$body")
      [[ -f "$ICON" ]] && cmd+=(-i "$ICON")
      "${cmd[@]}" || true
      ;;
  esac
}

case "${1:-}" in
  --dismiss)
    dismiss
    ;;
  --send)
    shift
    TITLE="${1:-Claude Code}"
    BODY="${2:-}"
    DELAY="${3:-0}"

    dismiss

    if [[ "$DELAY" -gt 0 ]]; then
      nohup bash -c '
        sleep "$1"
        NOTIFY_SESSION="$2" NOTIFY_CWD="$3" "$0" --send "$4" "$5" 0
        rm -f "$6"
      ' "$0" "$DELAY" "$NOTIFY_SESSION" "$NOTIFY_CWD" "$TITLE" "$BODY" "$LOCK" \
        </dev/null &>/dev/null &
      echo $! > "$LOCK"
    else
      send "$TITLE" "$BODY"
    fi
    ;;
  *)
    echo "Usage: notify.sh --send TITLE BODY [DELAY] | --dismiss" >&2
    exit 1
    ;;
esac
