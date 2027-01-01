#!/usr/bin/env bash
# Validate a single Conventional Commits message (or, with --title, a PR title).
#
# The allowed types are defined once, in config/conventional-commits/types.txt.
# This script reads that file; do not duplicate the type list anywhere else.
#
# Usage:
#   scripts/check-conventional-commit.sh [message-file]   # read message from file, or stdin
#   scripts/check-conventional-commit.sh --title [file]    # single-line PR title, same rules
#
# Only the subject line is validated:
#   ^(type)(\(scope\))?(!)?: (.+)$
# The type must be in types.txt, the scope (if present) is free-form and
# non-empty, the description is non-empty, and "!" may appear before the
# colon to mark a breaking change. Body and footers are not rejected, so a
# "BREAKING CHANGE:" footer passes in a commit message. There is no
# exemption: every message passed to this script is validated.
#
# In --title mode (a PR title) the input must be a single line, so a
# "BREAKING CHANGE:" footer cannot be carried: a title containing one is
# rejected. Breaking changes in PR titles must use the "!" form instead.
set -euo pipefail

title_mode=0
message_file=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --title)
      title_mode=1
      shift
      ;;
    -h|--help)
      sed -n '2,20p' "$0"
      exit 0
      ;;
    --*)
      echo "error: unknown option: $1" >&2
      exit 2
      ;;
    *)
      if [[ -n "$message_file" ]]; then
        echo "error: unexpected extra argument: $1" >&2
        exit 2
      fi
      message_file="$1"
      shift
      ;;
  esac
done

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
types_file="$repo_root/config/conventional-commits/types.txt"

if [[ ! -f "$types_file" ]]; then
  echo "error: allowed-types definition not found: $types_file" >&2
  exit 2
fi

if [[ -n "$message_file" ]]; then
  if [[ ! -f "$message_file" ]]; then
    echo "error: message file not found: $message_file" >&2
    exit 2
  fi
  message="$(cat "$message_file")"
else
  message="$(cat)"
fi

if [[ -z "${message//[[:space:]]/}" ]]; then
  echo "error: empty commit message" >&2
  exit 1
fi

if [[ "$title_mode" -eq 1 ]]; then
  # A PR title is a single line.
  line_count="$(printf '%s\n' "$message" | grep -c . || true)"
  if [[ "$line_count" -ne 1 ]]; then
    echo "error: PR title must be a single line" >&2
    exit 1
  fi
  # A PR title cannot carry a footer, so a "BREAKING CHANGE:" footer is
  # not accepted here: use the "!" form (e.g. 'feat!: ...') instead.
  if printf '%s' "$message" | grep -q '^BREAKING CHANGE:'; then
    echo "error: PR titles cannot carry a 'BREAKING CHANGE:' footer; use the '!' form instead" >&2
    exit 1
  fi
fi

subject="$(printf '%s' "$message" | head -n 1)"
subject="${subject%$'\r'}"

if [[ -z "${subject//[[:space:]]/}" ]]; then
  echo "error: empty commit subject" >&2
  exit 1
fi

# ^(type)(\(scope\))?(!)?: (.+)$
if [[ ! "$subject" =~ ^([A-Za-z]+)(\(([^()]+)\))?(!)?:\ (.+)$ ]]; then
  echo "error: subject is not a Conventional Commit: '$subject'" >&2
  echo "expected: <type>(<optional scope>)!?: <description>" >&2
  exit 1
fi

type="${BASH_REMATCH[1]}"
description="${BASH_REMATCH[5]}"

if [[ -z "${description//[[:space:]]/}" ]]; then
  echo "error: description must not be empty: '$subject'" >&2
  exit 1
fi

if ! grep -qxF "$type" "$types_file"; then
  echo "error: unknown type '$type' (allowed types are defined in config/conventional-commits/types.txt)" >&2
  exit 1
fi

exit 0
