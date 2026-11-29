#!/usr/bin/env bash
# Sourced first by common.sh, before any helper, so it must stay valid for bash 3.2
# (macOS /bin/bash). Makes sure the scripts run in bash 4.3 or newer; on a Mac that
# bash comes from nix-darwin, which deploy.sh installs when it is missing.

bash_is_modern() {
  [ "${BASH_VERSINFO[0]}" -gt 4 ] || { [ "${BASH_VERSINFO[0]}" -eq 4 ] && [ "${BASH_VERSINFO[1]}" -ge 3 ]; }
}

bootstrap_fail() {
  echo "Error: $*" >&2
  exit 1
}

dot_bootstrap() {
  case "$OSTYPE" in
    darwin*) ;;
    *)
      bash_is_modern || bootstrap_fail "bash 4.3 or newer is required, this is $BASH_VERSION"
      return 0
      ;;
  esac

  . "$DOTFILES/utils/nixdarwinhelpers.sh"
  nix_add_to_path
  if ! command -v darwin-rebuild >/dev/null 2>&1; then
    [ "$DOT_BOOTSTRAP_INSTALL" = 1 ] || bootstrap_fail "nix-darwin is not installed, run deploy.sh first"
    # arguments are not parsed yet at this point
    case " $* " in
      *" --yes "*|*" -y "*) export DOTYES=1 ;;
    esac
    command -v nix >/dev/null 2>&1 || nix_install || bootstrap_fail "Nix install failed"
    nixdarwin_install || bootstrap_fail "nix-darwin install failed"
  fi

  if bash_is_modern; then
    unset DOT_RELAUNCHED
    return 0
  fi
  local newbash=/run/current-system/sw/bin/bash
  [ -x "$newbash" ] || bootstrap_fail "no bash in the nix-darwin system profile, add bash to its packages"
  [ -z "$DOT_RELAUNCHED" ] || bootstrap_fail "$newbash is still older than bash 4.3"
  export DOT_RELAUNCHED=1
  exec "$newbash" "$0" "$@"
}

dot_bootstrap "$@"
