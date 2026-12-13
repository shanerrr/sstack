#!/usr/bin/env bash
# Append one sanitized row to the overhaul decision trail TSV.
# Usage: bash scripts/log-decision.sh <logfile> <phase> <decision> <why> <evidence> <result>
set -euo pipefail

if [ "$#" -ne 6 ]; then
  echo "Usage: bash scripts/log-decision.sh <logfile> <phase> <decision> <why> <evidence> <result>" >&2
  exit 2
fi

LOGFILE="$1"
shift

mkdir -p "$(dirname "$LOGFILE")"
if [ ! -s "$LOGFILE" ]; then
  printf 'ts\tphase\tdecision\twhy\tevidence\tresult\n' > "$LOGFILE"
fi

sanitize() {
  local s="$1"
  # Replace tabs and newlines with single spaces and trim edges
  s="$(printf '%s' "$s" | tr '\t\r\n' '   ' | sed 's/^ *//; s/ *$//')"
  # Guard against spreadsheet formula injection
  case "$s" in
    =*|+*) s="'$s" ;;
    -*|@*) s="'$s" ;;
  esac
  printf '%s' "$s"
}

TS="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
PHASE="$(sanitize "$1")"
DECISION="$(sanitize "$2")"
WHY="$(sanitize "$3")"
EVIDENCE="$(sanitize "$4")"
RESULT="$(sanitize "$5")"

printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$TS" "$PHASE" "$DECISION" "$WHY" "$EVIDENCE" "$RESULT" >> "$LOGFILE"
