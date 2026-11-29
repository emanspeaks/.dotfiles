#!/usr/bin/env bash
# A package lists the system packages it needs in a file named after the manager:
# msys2, apt, dnf, pacman or nix (nix-darwin and plain nix both read nix)

detect_pkgmgr() {
  if [ -n "$MSYSTEM" ]; then
    echo msys2
    return
  fi
  if [[ "$DOTOS" == darwin ]]; then
    echo nix-darwin
    return
  fi
  local cmd
  for cmd in nix apt-get dnf pacman; do
    if command -v "$cmd" >/dev/null 2>&1; then
      echo "${cmd%-get}"
      return
    fi
  done
  echo none
}

# Detected once, then inherited by the scripts this one starts; set it yourself to override
export DOTPKGMGR="${DOTPKGMGR:-$(detect_pkgmgr)}"

pkgmgr_listfile() {
  case "$DOTPKGMGR" in
    nix-darwin) echo nix ;;
    *)          echo "$DOTPKGMGR" ;;
  esac
}

# Prints the system packages that package dir $1 lists for this manager
syspkg_names() {
  parse_pattern_file "$1/$(pkgmgr_listfile)"
}

apt_install() {
  if [[ -z "$DOT_APT_UPDATED" ]]; then
    run_as_root apt-get update || return 1
    export DOT_APT_UPDATED=1
  fi
  run_as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
}

syspkg_install() {
  local pkgdir="$1"
  local listfile="$pkgdir/$(pkgmgr_listfile)"
  [ -f "$listfile" ] || return 0
  # nix-darwin installs every package's list in one rebuild, see nixdarwin_sync_packages
  [[ "$DOTPKGMGR" == nix-darwin ]] && return 0

  local names=($(syspkg_names "$pkgdir"))
  if [ ${#names[@]} -eq 0 ]; then
    warn "No $DOTPKGMGR packages found in $listfile"
    return 1
  fi
  pkg_info "* Installing $DOTPKGMGR packages for $listfile:"
  local name
  for name in "${names[@]}"; do
    pkg_info "  * $name"
  done

  case "$DOTPKGMGR" in
    apt|dnf|pacman)
      if ! can_run_as_root; then
        warn "Not root and no sudo, skipping $DOTPKGMGR packages for $listfile"
        return 0
      fi
      ;;
  esac
  case "$DOTPKGMGR" in
    msys2)  pacboy -S --noconfirm --needed "${names[@]}" ;;
    apt)    apt_install "${names[@]}" ;;
    dnf)    run_as_root dnf install -y "${names[@]}" ;;
    pacman) run_as_root pacman -S --noconfirm --needed "${names[@]}" ;;
    nix)    nix --extra-experimental-features "$NIX_FEATURES" profile install "${names[@]/#/nixpkgs#}" ;;
    *)      die "Unknown package manager $DOTPKGMGR" ;;
  esac || die "Failed to install $DOTPKGMGR packages"
  echo
}

# Runs before any package is pulled, for managers that install everything in one step
syspkg_prepare() {
  case "$DOTPKGMGR" in
    nix-darwin) nixdarwin_sync_packages ;;
    none)       warn "No supported package manager found, system packages will not be installed" ;;
  esac
}
