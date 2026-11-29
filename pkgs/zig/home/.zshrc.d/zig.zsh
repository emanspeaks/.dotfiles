# zsh counterpart of .bashrc.d/zig.sh
# https://codeberg.org/ziglang/shell-completions/issues/20
completions_dir="${XDG_DATA_HOME:-"$HOME/.local/share"}/zsh/site-functions"
mkdir -p "$completions_dir"
zig_completion="$completions_dir/_zig"
[ -f "$zig_completion" ] || curl -L --output "$zig_completion" "https://codeberg.org/ziglang/shell-completions/raw/branch/master/_zig"

# compinit already ran (oh-my-zsh), so register the function by hand
if [ -s "$zig_completion" ] && (( $+functions[compdef] )); then
  fpath=("$completions_dir" $fpath)
  autoload -Uz _zig
  compdef _zig zig
fi
