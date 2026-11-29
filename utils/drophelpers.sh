# After links in $2 were removed: removes the dir if it is now empty, or collapses it into
# a link when only one package's links remain. Never touches a dir listed in noln.
drop_cleanup_dir() {
  local src="$1"
  local dest="$2"
  local skiplevel="$3"
  local -n cleanup_nolnref="$4"

  # first check skiplevel; since we're looking at one dir up, add one
  local checklevel=$((skiplevel + 1))
  if [[ $checklevel -gt 0 ]]; then
    debug "$BASH_SOURCE" "$LINENO" "${INVERT}dir above: dest=$dest skiplevel=$checklevel, skipping cleanup"
    return 0
  fi
  # we only need to check this if dest is not in noln
  # because if it's in noln, we shouldn't try to touch it.
  # stripped src should be equivalent to dest stripped of its "base"
  local srcpkgdir srcprel
  split_pkgdir_path "$src" srcpkgdir srcprel
  local nolndir="${srcprel#*/}"
  debug "$BASH_SOURCE" "$LINENO" match="$nolndir/" "array=(${cleanup_nolnref[@]})"
  breakpoint "$BASH_SOURCE" "$LINENO"
  if array_contains "$nolndir/" "${cleanup_nolnref[@]}"; then
    debug "$BASH_SOURCE" "$LINENO" "Dir $nolndir/ in full noln, skipping empty check"
    return 0
  fi

  # ok we are not in noln or skiplevel, so we can proceed with cleanup
  local destremain=()
  readarray -t destremain < <(find "$dest" -mindepth 1 -maxdepth 1)
  if [[ ${#destremain[@]} -eq 0 ]]; then
    debug "$BASH_SOURCE" "$LINENO" "Dir $dest is now empty, rmdir"
    if [[ -d "$dest" ]]; then
      debug "$BASH_SOURCE" "$LINENO" rmdir -v "$dest"
      breakpoint "$BASH_SOURCE" "$LINENO"
      rmdir -v "$dest" || die "Failed to remove directory $dest"
    elif [[ -L "$dest" ]]; then
      debug "$BASH_SOURCE" "$LINENO" rm -v "$dest"
      breakpoint "$BASH_SOURCE" "$LINENO"
      rm -v "$dest" || die "Failed to remove link $dest"
    fi
    return 0
  fi

  debug "$BASH_SOURCE" "$LINENO" "Dir $dest still has contents"
  local destpkgs=()
  local testpath linktgt linkpkgdir linkprel
  for testpath in "${destremain[@]}"; do
    # only clean up if only links remain, and only if all links are ours
    linktgt=""
    [[ -L "$testpath" ]] && linktgt=$(readlink "$testpath")  # no -f, do not resolve link, use the nominal path
    if [[ "$linktgt" != "$DOTPKGDIR/"* ]]; then
      debug "$BASH_SOURCE" "$LINENO" "Dir $dest has contents other than our package links, skipping cleanup"
      return 0
    fi
    split_pkgdir_path "$linktgt" linkpkgdir linkprel
    destpkgs+=("${linkpkgdir##*/}")
  done
  unique_into destpkgs "${destpkgs[@]}"
  if [[ ${#destpkgs[@]} -eq 1 ]]; then
    local pkg="${destpkgs[0]}"
    debug "$BASH_SOURCE" "$LINENO" "Only pkg $pkg links remain in $dest, performing cleanup"
    # link to the remaining package's copy of this directory, not the one being dropped
    replace_dir_with_link "$DOTPKGDIR/$pkg/$srcprel" "$dest" $((skiplevel + 1)) || die "Failed to replace directory $dest with link to $DOTPKGDIR/$pkg/$srcprel"
  else
    debug "$BASH_SOURCE" "$LINENO" "Multiple pkg links remain in $dest, skipping cleanup"
  fi
}

drop_src_dest_skiplevel_fullnolnref_noln() {
  local src="$1"
  local dest="$2"
  local skiplevel="$3"
  local fullnolnname="$4"
  local noln=()
  unique_into noln "${@:5}"  # remove duplicates just in case
  debug "$BASH_SOURCE" "$LINENO" "drop_src_dest_skiplevel_fullnolnref_noln src=$src dest=$dest skiplevel=$skiplevel noln=(${noln[@]})"
  breakpoint "$BASH_SOURCE" "$LINENO"

  # get the first path part of each src path
  local first=()
  list_top_entries "$src" first
  # strip trailing slashes from src and dest before we concatenate with $p,
  # otherwise we might end up with double slashes which can cause problems with string-matching paths
  src="${src%/}"
  dest="${dest%/}"
  local touched=
  for p in "${first[@]}"; do
    [[ -z "$p" ]] && die "Unexpected empty path part for src=$src dest=$dest first=(${first[@]})"
    debug "$BASH_SOURCE" "$LINENO" src=$src dest=$dest p=$p
    breakpoint "$BASH_SOURCE" "$LINENO"
    # check if the first path part is in noln as a file or explicit directory.
    # since we have to check the file entry as well, we do this manually instead of calling filter_noln
    local skip=
    local skipdir=
    local pnoln=()
    for nolnentry in "${noln[@]}"; do
      debug "$BASH_SOURCE" "$LINENO" nolnentry=$nolnentry p=$p
      case "$nolnentry" in
        "$p") debug "$BASH_SOURCE" "$LINENO" "${INVERT}Skipping $p${NOINVERT}"; skip=1; break ;;
        "$p/") debug "$BASH_SOURCE" "$LINENO" "dir in noln, pull never links it: $p/"; skipdir=1 ;;
        "$p/"*) pnoln+=("${nolnentry#"$p/"}"); debug "$BASH_SOURCE" "$LINENO" "pnoln=(${pnoln[@]})" ;;
      esac
    done
    [[ $skip ]] && continue

    local srcp="$src/$p"
    local destp="$dest/$p"
    debug "$BASH_SOURCE" "$LINENO" "srcp=$srcp destp=$destp"

    # pull only links at skiplevel 0 or below, and never links a dir that is in noln
    if [[ $skiplevel -le 0 && -z "$skipdir" && -L "$destp" ]]; then
      if is_link_match "$srcp" "$destp"; then
        debug "$BASH_SOURCE" "$LINENO" "Link $destp -> $srcp confirmed, removing link"
        debug "$BASH_SOURCE" "$LINENO" rm -v "$destp"
        breakpoint "$BASH_SOURCE" "$LINENO"
        rm -v "$destp" || die "Failed to remove link $destp"
        touched=1
      else
        warn "Link $destp does not point to $srcp, skipping"
      fi
    elif [[ -d "$destp" && ! -L "$destp" ]]; then
      # a real directory: descend the tree. we never descend through a link.
      local pkgdir prel
      split_pkgdir_path "$srcp" pkgdir prel
      if should_skip_recurse_pkgdir_path "$pkgdir" "$prel"; then
        debug "$BASH_SOURCE" "$LINENO" "${INVERT}Path $prel is in pkgdir norecurse${NOINVERT}"
      else
        debug "$BASH_SOURCE" "$LINENO" "Descending into directory $srcp ($destp)"
        drop_src_dest_skiplevel_fullnolnref_noln "$srcp" "$destp" $((skiplevel - 1)) "$fullnolnname" "${pnoln[@]}"
        touched=1
      fi
    fi
  done

  # something changed below dest, so see whether dest itself is now empty or collapsible
  [[ -n "$touched" ]] && drop_cleanup_dir "$src" "$dest" "$skiplevel" "$fullnolnname"
  return 0
}

drop_pkg() {
  local pkg="$1"
  local pkgdir="$DOTPKGDIR/$pkg"
  drop_info "DROP: $pkg ($pkgdir)"
  local drop_home_filenoln=()
  local drop_root_filenoln=()
  local drop_userprofile_filenoln=()
  noln_for_pkgdir_home_root_userprofile "$pkgdir" drop_home_filenoln drop_root_filenoln drop_userprofile_filenoln
  # before the walk, so dirs left empty by it are cleaned up
  wincopy_drop_pkg "$pkg"

  if [ -d "$pkgdir/home" ]; then
    pkg_info "* Dropping home for package $pkg"
    local drop_home_noln=("${HOME_NOLN[@]}" "${drop_home_filenoln[@]}")
    drop_src_dest_skiplevel_fullnolnref_noln "$pkgdir/home" ~ 0 drop_home_noln "${drop_home_noln[@]}"
  fi

  if [ -d "$pkgdir/root" ]; then
    pkg_info "* Dropping root for package $pkg"
    local drop_root_noln=("${ROOT_NOLN[@]}" "${drop_root_filenoln[@]}")
    drop_src_dest_skiplevel_fullnolnref_noln "$pkgdir/root" / 1 drop_root_noln "${drop_root_noln[@]}"
  fi

  if [ -d "$pkgdir/userprofile" ] && has_userprofile; then
    pkg_info "* Dropping userprofile for package $pkg"
    local drop_userprofile_noln=("${USERPROFILE_NOLN[@]}" "${drop_userprofile_filenoln[@]}")
    drop_src_dest_skiplevel_fullnolnref_noln "$pkgdir/userprofile" "$(cygpath -ua "$USERPROFILE")" 0 drop_userprofile_noln "${drop_userprofile_noln[@]}"
  fi
}
