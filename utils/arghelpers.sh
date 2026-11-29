#!/usr/bin/env bash
handle_option() {
  # default impl: unknown option, die
  # return the number of args consumed by the option so the caller can shift them
  die "Unknown option: $1"
  return 1
}

handle_positional_args() {
  # default impl: do nothing
  return 0
}

parse_args() {
  local consumed
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --debug)
        set_debug
        shift
        ;;
      --debug2)
        set_debug 2
        shift
        ;;
      --trace)
        set_trace
        shift
        ;;
      --yes|-y)
        export DOTYES=1
        shift
        ;;
      -*)
        handle_option "$@"
        consumed=$?
        [ "$consumed" -gt 0 ] || die "handle_option consumed no arguments for $1"
        shift "$consumed"
        ;;
      *)
        break
    esac
  done
  handle_positional_args "$@"
}
