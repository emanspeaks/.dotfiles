#!/usr/bin/env bash
# this file is sourced by pull.sh, so any functions or variables there are available here

# oh-my-zsh and its external plugins are git checkouts, not system packages
# shellcheck disable=SC2168
local omzdir=~/.oh-my-zsh
if [ ! -d "$omzdir" ]; then
  info installing oh-my-zsh
  git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$omzdir" || die failed to install oh-my-zsh
fi

# shellcheck disable=SC2168
local plugin url
while read -r plugin url; do
  [ -d "$omzdir/custom/plugins/$plugin" ] && continue
  info installing oh-my-zsh plugin $plugin
  git clone --depth 1 "$url" "$omzdir/custom/plugins/$plugin" || die failed to install oh-my-zsh plugin $plugin
done < <(parse_pattern_file "$DOTPKGDIR/zsh/omz-plugins")
