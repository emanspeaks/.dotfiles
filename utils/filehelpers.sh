parse_pattern_file() {
  local path="$1"
  [ -f "$path" ] && sed 's/^[[:space:]]*//;s/#[[:print:]]*$//;s/[[:space:]]*$//' "$path" | grep . | sort -u
}

parse_pattern_file_linesref() {
  local path="$1"
  local -n linesref="$2"
  if [ -f "$path" ]; then
    readarray -t linesref < <(parse_pattern_file "$path")
    return 0
  else
    linesref=()
    return 1
  fi
}

# Escapes ERE metacharacters (and the sed / delimiter) in $1
regex_escape() {
  sed 's/[][\\.*^$/+?(){}|]/\\&/g' <<< "$1"
}

# Applies a sed -E script to $DOTMACHFILE through the redirect, so the symlink survives
# and a failed sed leaves the file untouched
edit_machfile() {
  local content
  content=$(sed -E "$1" "$DOTMACHFILE") || return 1
  printf '%s\n' "$content" > "$DOTMACHFILE"
}

# Prepends // to the line in $DOTMACHFILE for package $1
add_pkg_drop_marker() {
  edit_machfile "s/^([[:space:]]*)($(regex_escape "$1"))([[:space:]]*(#.*)?\$)/\1\/\/\2\3/"
}

# Turns the //$1 drop marker in $DOTMACHFILE into a comment
comment_pkg_drop_marker() {
  edit_machfile "s/^([[:space:]]*)\/\/($(regex_escape "$1"))([[:space:]]*(#.*)?\$)/\1#\2\3/"
}

# True if package $1 is listed in $DOTMACHFILE (exact name, comments and indentation ignored)
pkg_in_machfile() {
  parse_pattern_file "$DOTMACHFILE" | grep -qxF -- "$1"
}

# Sets the array named $2 to the top-level entries of directory $1
# (files, links and non-empty directories)
list_top_entries() {
  local -n _top_ref="$2"
  local _top_entry _top_sub _top_restore
  # globs, not find -printf, which BSD find lacks
  _top_restore=$(shopt -p nullglob dotglob)
  shopt -s nullglob dotglob
  _top_ref=()
  for _top_entry in "${1%/}"/*; do
    if [[ -L "$_top_entry" || -f "$_top_entry" ]]; then
      _top_ref+=("${_top_entry##*/}")
    elif [[ -d "$_top_entry" ]]; then
      _top_sub=("$_top_entry"/*)
      [[ ${#_top_sub[@]} -gt 0 ]] && _top_ref+=("${_top_entry##*/}")
    fi
  done
  eval "$_top_restore"
}
