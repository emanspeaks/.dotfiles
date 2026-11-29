filter_noln() {
  declare -n newnoln_ref="$1"
  local parent="$2"
  shift 2
  local filtnoln=("$@")
  newnoln_ref=()
  for nolnentry in "${filtnoln[@]}"; do
    debug "$BASH_SOURCE" "$LINENO" "nolnentry=$nolnentry parent=$parent, newnoln_ref=(${newnoln_ref[@]})"
    [[ "$nolnentry" == "$parent"/* ]] && newnoln_ref+=("${nolnentry#"$parent/"}")
  done
}

noln_for_pkgdir_home_root_userprofile() {
  local pkgdir="$1"
  declare -n home_noln_ref="$2"
  declare -n root_noln_ref="$3"
  declare -n userprofile_noln_ref="$4"
  home_noln_ref=()
  root_noln_ref=()
  userprofile_noln_ref=()

  local pkgdir_nolnfile="$pkgdir/noln"
  local pkgdir_noln=()

  if [ -f "$pkgdir_nolnfile" ]; then
    debug "$BASH_SOURCE" "$LINENO" found noln file "$pkgdir_nolnfile"
    parse_pattern_file_linesref "$pkgdir_nolnfile" pkgdir_noln
  fi

  # wincopy files are copied, not linked, and the dirs above them are never linked whole
  local copies=() entry
  wincopy_entries_pkgdir_ref "$pkgdir" copies
  for entry in "${copies[@]}"; do
    pkgdir_noln+=("$entry")
    while [[ "$entry" == */*/* ]]; do
      entry="${entry%/*}"
      pkgdir_noln+=("$entry/")
    done
  done

  filter_noln home_noln_ref "home" "${pkgdir_noln[@]}"
  filter_noln root_noln_ref "root" "${pkgdir_noln[@]}"
  filter_noln userprofile_noln_ref "userprofile" "${pkgdir_noln[@]}"
}

# Per-package norecurse entries, newline separated, so each file is read once per run
declare -A NORECURSE_CACHE=()

should_skip_recurse_pkgdir_path() {
  local pkgdir="$1"
  local path="${2%/}/"
  local pkg="${pkgdir##*/}"
  if [[ -z "${NORECURSE_CACHE[$pkg]+x}" ]]; then
    local entries=()
    local norecursefile="$pkgdir/norecurse"
    if [ -f "$norecursefile" ]; then
      debug "$BASH_SOURCE" "$LINENO" found norecurse file "$norecursefile"
      parse_pattern_file_linesref "$norecursefile" entries
    fi
    local IFS=$'\n'
    NORECURSE_CACHE[$pkg]="${entries[*]}"
  fi
  [[ $'\n'"${NORECURSE_CACHE[$pkg]}"$'\n' == *$'\n'"$path"$'\n'* ]]
}

filter_noln_for_path_nolnref() {
  local path="$1"
  # declare -n newnoln_ref="$2"
  local pkgdir nolnrelpath
  split_pkgdir_path "$path" pkgdir nolnrelpath  # /home/user/.dotfiles/pkgs/bar, home/.config
  debug "$BASH_SOURCE" "$LINENO" pkgdir="$pkgdir" nolnrelpath="$nolnrelpath"
  local home_noln=()
  local root_noln=()
  local userprofile_noln=()
  noln_for_pkgdir_home_root_userprofile "$pkgdir" home_noln root_noln userprofile_noln
  case "$path" in
    "$pkgdir/home/"*)
      filter_noln "$2" "${nolnrelpath#home/}" "${home_noln[@]}"
      ;;
    "$pkgdir/root/"*)
      filter_noln "$2" "${nolnrelpath#root/}" "${root_noln[@]}"
      ;;
    "$pkgdir/userprofile/"*)
      filter_noln "$2" "${nolnrelpath#userprofile/}" "${userprofile_noln[@]}"
      ;;
    *)
      die "Link target $path is not in home, root, or userprofile"
      ;;
  esac
}
