#!/usr/bin/env bash
# wincopy: files a package copies instead of links on Windows, where tools that save by
# renaming over a file (Claude Code, the Git for Windows installer) replace the link.
# Each pull copies live edits back into the repo before git pull, then copies the repo out;
# the hash recorded at each copy tells which side changed since.

# Live paths this machine manages as copies: "<sha1>\t<path>" per line
WINCOPY_STATE="$DOTCFGDIR/wincopies"

# Sets the array named $2 to the wincopy entries of package dir $1 (empty off Windows)
wincopy_entries_pkgdir_ref() {
  local -n _wincopy_ref="$2"
  _wincopy_ref=()
  [[ "$DOTOS" == windows ]] || return 0
  parse_pattern_file_linesref "$1/wincopy" _wincopy_ref || true
}

# Prints the live path of wincopy entry $1; fails for a userprofile entry without a user profile
wincopy_dest() {
  case "$1" in
    home/*) echo "$HOME/${1#home/}" ;;
    root/*) echo "/${1#root/}" ;;
    userprofile/*)
      has_userprofile || return 1
      echo "$(cygpath -ua "$USERPROFILE")/${1#userprofile/}"
      ;;
    *) die "wincopy entry $1 is not under home/, root/ or userprofile/" ;;
  esac
}

wincopy_hash() {
  local sum
  sum=$(sha1sum < "$1") || die "Failed to hash $1"
  echo "${sum%% *}"
}

# Prints the hash recorded when live path $1 was last copied; nothing if it is not managed
wincopy_recorded() {
  [[ -f "$WINCOPY_STATE" ]] || return 0
  P="$1" awk -F'\t' '$2 == ENVIRON["P"] { print $1 }' "$WINCOPY_STATE"
}

wincopy_forget() {
  [[ -f "$WINCOPY_STATE" ]] || return 0
  local rest
  rest=$(P="$1" awk -F'\t' '$2 != ENVIRON["P"]' "$WINCOPY_STATE")
  if [[ -n "$rest" ]]; then
    printf '%s\n' "$rest" > "$WINCOPY_STATE"
  else
    : > "$WINCOPY_STATE"
  fi
}

# Records that live path $1 and the repo both hold the content with hash $2
wincopy_record() {
  wincopy_forget "$1"
  mkdir -p "$(dirname "$WINCOPY_STATE")" || die "Failed to create directory for $WINCOPY_STATE"
  printf '%s\t%s\n' "$2" "$1" >> "$WINCOPY_STATE"
}

# Copies the live copies of package $1 that changed, where the repo copy did not, back into the repo
wincopy_harvest_pkg() {
  local pkgdir="$DOTPKGDIR/$1"
  local entries=() entry src dest recorded live repo
  wincopy_entries_pkgdir_ref "$pkgdir" entries
  for entry in "${entries[@]}"; do
    src="$pkgdir/$entry"
    dest=$(wincopy_dest "$entry") || continue
    [[ -f "$src" && -f "$dest" && ! -L "$dest" ]] || continue
    recorded=$(wincopy_recorded "$dest")
    # only a copy this machine deployed holds edits worth keeping
    [[ -n "$recorded" ]] || continue
    live=$(wincopy_hash "$dest")
    [[ "$live" == "$recorded" ]] && continue
    repo=$(wincopy_hash "$src")
    # both sides changed to the same content: already in sync
    if [[ "$live" == "$repo" ]]; then
      wincopy_record "$dest" "$live"
      continue
    fi
    if [[ "$repo" == "$recorded" ]]; then
      cp -- "$dest" "$src" || die "Failed to copy $dest back to $src"
      wincopy_record "$dest" "$live"
      info "Copied changed $dest back into $(strip_dotfiles_from_path "$src")"
    else
      warn "$dest and $(strip_dotfiles_from_path "$src") both changed; the pull will ask which to keep"
    fi
  done
}

# Runs wincopy_harvest_pkg for each package named; a // drop prefix is ignored
wincopy_harvest_pkgs() {
  [[ "$DOTOS" == windows ]] || return 0
  local pkg
  for pkg in "$@"; do
    pkg="${pkg#//}"
    [[ -n "$pkg" && -d "$DOTPKGDIR/$pkg" ]] || continue
    wincopy_harvest_pkg "$pkg"
  done
}

# Copies the wincopy files of package $1 out to their live paths
wincopy_deploy_pkg() {
  local pkgdir="$DOTPKGDIR/$1"
  local entries=() entry src dest linktgt repo
  wincopy_entries_pkgdir_ref "$pkgdir" entries
  for entry in "${entries[@]}"; do
    src="$pkgdir/$entry"
    dest=$(wincopy_dest "$entry") || continue
    if [[ ! -f "$src" ]]; then
      warn "wincopy entry $entry is not a file in $pkgdir, skipping"
      continue
    fi
    repo=$(wincopy_hash "$src")
    if [[ -L "$dest" ]]; then
      # a link from before this package used wincopy
      linktgt=$(readlink "$dest")
      [[ "$linktgt" == "$DOTPKGDIR/"* ]] || die "Existing link $dest -> $linktgt is outside dotfiles.  Cannot replace it with a copy."
      rm -v "$dest" || die "Failed to remove link $dest"
    elif [[ -e "$dest" && "$(realpath "$dest")" == "$(realpath "$src")" ]]; then
      warn "$dest reaches the repo through a linked directory; leaving it linked"
      continue
    elif [[ -f "$dest" ]]; then
      local live
      live=$(wincopy_hash "$dest")
      if [[ "$live" == "$repo" ]]; then
        wincopy_record "$dest" "$repo"
        continue
      fi
      # unchanged since the last copy means only the repo moved on; anything else needs a look
      if [[ "$live" != "$(wincopy_recorded "$dest")" ]]; then
        error "$dest differs from $src. Would you like to diff?"
        confirm && diff -u "$dest" "$src"
        info "Replace $dest with the repo copy?"
        if ! confirm; then
          warn "Leaving $dest as is; copy one over the other by hand and pull again"
          continue
        fi
      fi
    elif [[ -e "$dest" ]]; then
      die "$dest exists but is not a file"
    fi
    mkdir -p "$(dirname "$dest")" || die "Failed to create directory for $dest"
    cp -v -- "$src" "$dest" || die "Failed to copy $src to $dest"
    wincopy_record "$dest" "$repo"
  done
}

# Removes the live copies of package $1 that match the repo; keeps changed ones
wincopy_drop_pkg() {
  local pkgdir="$DOTPKGDIR/$1"
  local entries=() entry src dest
  wincopy_entries_pkgdir_ref "$pkgdir" entries
  for entry in "${entries[@]}"; do
    src="$pkgdir/$entry"
    dest=$(wincopy_dest "$entry") || continue
    if [[ -L "$dest" ]]; then
      if is_link_match "$src" "$dest"; then
        rm -v "$dest" || die "Failed to remove link $dest"
      else
        warn "Link $dest does not point to $src, skipping"
      fi
    elif [[ -f "$dest" ]]; then
      if [[ -f "$src" ]] && cmp -s "$dest" "$src"; then
        rm -v "$dest" || die "Failed to remove copy $dest"
      else
        warn "$dest differs from $src; leaving it in place"
      fi
    fi
    wincopy_forget "$dest"
  done
}
