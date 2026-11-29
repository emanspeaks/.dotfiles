#!/usr/bin/env bash
DOTFILES="${DOTFILES:-$(dot-whereami)}"
. "$DOTFILES/utils/common.sh"

inputpkgs=

handle_positional_args() {
  inputpkgs=("$@")
  shift $#
}

parse_args "$@"
shift $#

# Sets pkgs to the packages named on the command line, or else every one in $DOTMACHFILE
select_pkgs() {
  local filepkgs pkg
  filepkgs=$(parse_pattern_file "$DOTMACHFILE")
  if [ -n "$inputpkgs" ]; then
    pkgs=()
    for pkg in "${inputpkgs[@]}"; do
      if grep -qxF -- "$pkg" <<< "$filepkgs"; then
        pkgs+=("$pkg")
      else
        die "Package $pkg not found in $DOTMACHFILE"
      fi
    done
  else
    readarray -t pkgs < <(echo "$filepkgs")
  fi
}

success "Pulling dotfiles packages..."
cd "$DOTFILES" || die "Cannot cd to $DOTFILES"
# live copies go back into the repo first, so git pull guards their edits like any others
select_pkgs
wincopy_harvest_pkgs "${pkgs[@]}"
git pull || warn "Failed to pull latest changes from git. Continuing with local copy of dotfiles."
select_pkgs

syspkg_prepare

pulled=0
failed=0
dropped=0
for pkg in "${pkgs[@]}"; do
  drop=0
  if [[ $pkg == //* ]]; then
    drop=1
    pkg="${pkg:2}"
  fi
  [[ $pkg == "$MACHINEPKG" ]] && [[ $drop -eq 0 ]] && init_machine_base_pkgdir
  if [ -d "$(pkg_name_to_pkgdir "$pkg")" ]; then
    if [ $drop -eq 1 ]; then
      if drop_pkg "$pkg"; then
        comment_pkg_drop_marker "$pkg"
        (( dropped++ ));
      else
        (( failed++ ))
        warn "Failed to drop package $pkg. Continuing with next package."
      fi
    elif ! pkg_supports_os "$(pkg_name_to_pkgdir "$pkg")"; then
      warn "Package $pkg does not support $DOTOS. Skipping pull for this package."
    elif pull_pkg "$pkg" 0; then
      (( pulled++ ));
    else
      (( failed++ ))
      warn "Failed to pull package $pkg. Continuing with next package."
    fi
  else
    warn "Package $pkg does not exist. Skipping pull for this package."
  fi
done

echo
if [ $pulled -gt 0 ]; then
  if [ $failed -gt 0 ]; then
    warn "$failed packages failed to pull"
  fi
  success "$pulled Dotfiles packages pulled"
  if [ $dropped -gt 0 ]; then
    success "$dropped Dotfiles packages dropped"
  fi
elif [ $dropped -gt 0 ]; then
  success "All specified packages ($dropped) dropped"
elif [ $failed -gt 0 ]; then
  error "All specified packages ($failed) failed to pull"
else
  warn "No packages were pulled"
fi
echo
if [ $failed -eq 0 ]; then
  rcscript=
  ppcmdline=$(parent_cmdline)
  # shellcheck disable=SC2088  # literal ~ for display only
  case "$ppcmdline" in
    *bash*) rcscript='~/.bashrc' ;;
    *zsh*) rcscript='~/.zshrc' ;;
  esac
  if [ -n "$rcscript" ]; then
    success "Don't forget to run \`. $rcscript\` to apply any changes to your current shell session"
  else
    warn "Unknown parent shell. Command line of PID $PPID is '$ppcmdline'"
  fi
else
  error "Dotfiles pull completed with $failed failures.  You should investigate before refreshing your shell session."
fi
exit $failed
