#!/usr/bin/env bash
which_os() {
  os=$(uname -s)
  case "$os" in
    Darwin)               os_name="darwin" ;;
    Linux)                os_name="linux" ;;
    MINGW*|MSYS*|CYGWIN*) os_name="windows" ;;
    *)                    die "unsupported OS: $os" ;;
  esac
  echo "$os_name"
}

# Detected once, then inherited by the scripts this one starts
export DOTOS="${DOTOS:-$(which_os)}"
[ -n "$DOTOS" ] || exit 1

# True on Windows when the user profile directory can be linked into
has_userprofile() {
  [[ "$DOTOS" == windows && -d "$USERPROFILE" ]]
}

# True if package dir $1 supports this OS: it has no os file, or that file lists $DOTOS
pkg_supports_os() {
  local osfile="$1/os"
  [ -f "$osfile" ] || return 0
  parse_pattern_file "$osfile" | grep -qxF -- "$DOTOS"
}

can_run_as_root() {
  [[ $EUID -eq 0 ]] || command -v sudo >/dev/null 2>&1
}

# Runs the arguments as root: directly when already root, through sudo otherwise
run_as_root() {
  if [[ $EUID -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

# Prints the command line of the process that started this script.
# MSYS2's ps has no -o, and macOS has no /proc, so try both.
parent_cmdline() {
  if [ -r "/proc/$PPID/cmdline" ]; then
    tr -d '\0' < "/proc/$PPID/cmdline"
  else
    ps -o comm= -p "$PPID" 2>/dev/null
  fi
}
