#!/usr/bin/env bash
# True if $1 is exactly one of the remaining arguments
array_contains() {
  local match="$1" entry
  shift
  for entry in "$@"; do
    [[ "$entry" == "$match" ]] && return 0
  done
  return 1
}

# Sets the array named $1 to the unique remaining arguments, keeping first-seen order
unique_into() {
  local -n _unique_out="$1"
  shift
  local -A _unique_seen=()
  local entry
  _unique_out=()
  for entry in "$@"; do
    [[ -n "${_unique_seen[$entry]+x}" ]] && continue
    _unique_seen[$entry]=1
    _unique_out+=("$entry")
  done
}
