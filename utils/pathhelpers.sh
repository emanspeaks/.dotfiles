DOTPKGDIR_REAL="$(realpath "$DOTPKGDIR")"

pkg_name_to_pkgdir() {
  echo "$DOTPKGDIR_REAL/$1"
}

abs_path_cwd() {
  local effcwd="$2"
  if [ -n "$effcwd" ]; then
    realpath -s --relative-to="$effcwd" "$1" 2>/dev/null
  else
    realpath -s "$1" 2>/dev/null
  fi
}

strip_dotfiles_from_path() {
  local path=$(abs_path_cwd "$1" "$2")
  if [[ "$path" == "$DOTFILES/"* ]]; then
    echo "${path#"$DOTFILES/"}"
  else
    echo "$1"
  fi
}

strip_machines_from_path() {
  local path=$(abs_path_cwd "$1" "$2")
  if [[ "$path" == "$DOTMACHDIR/"* ]]; then
    echo "${path#"$DOTMACHDIR/"}"
  else
    echo "$1"
  fi
}

strip_pkgdirroot_from_path() {
  local path=$(abs_path_cwd "$1" "$2")
  if [[ "$path" == "$DOTPKGDIR/"* ]]; then
    echo "${path#"$DOTPKGDIR/"}"
  else
    die "Path $path is not in DOTPKGDIR=$DOTPKGDIR"
  fi
}

pkgdir_to_name() {
  local pkgdir prel
  split_pkgdir_path "$1" pkgdir prel
  echo "${pkgdir##*/}"
}

extract_pkgdir_from_path() {
  local pkgdir prel
  split_pkgdir_path "$1" pkgdir prel
  echo "$pkgdir"
}

strip_pkgdir_from_path() {
  local pkgdir prel
  split_pkgdir_path "$1" pkgdir prel
  echo "$prel"
}

strip_left_path_part() {
  echo "${1#"$2/"}"
}

strip_trailing_slash() {
  echo "${1%/}"
}

strip_leftmost_path_part() {
  echo "${1#*/}"
}

# Splits a path under DOTPKGDIR into its package dir ($2) and the path within it ($3)
# Dies if the path is not under DOTPKGDIR
split_pkgdir_path() {
  local -n _split_pkgdir="$2" _split_prel="$3"
  local path
  path=$(abs_path_cwd "$1" "")
  [[ "$path" == "$DOTPKGDIR/"* ]] || die "Path $path is not in DOTPKGDIR=$DOTPKGDIR"
  local relpath="${path#"$DOTPKGDIR/"}"
  _split_pkgdir="$DOTPKGDIR_REAL/${relpath%%/*}"
  _split_prel="${relpath#*/}"
}
