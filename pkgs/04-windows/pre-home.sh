#!/usr/bin/env bash
# this file is sourced by pull.sh, so any functions or variables there are available here
[ -f  ~/.bashrc.d/gsudo.sh ] && . ~/.bashrc.d/gsudo.sh
if ! command -v sudo >/dev/null 2>&1 && command -v gsudo >/dev/null 2>&1; then
  info setting gsudo wrapper function
  [ -f  ~/.bashrc.d/gsudo.sh ] || ln -sv $DOTPKGDIR/04-windows/scripts/gsudo.sh ~/.bashrc.d/gsudo.sh
  . ~/.bashrc.d/gsudo.sh
fi

touch /c/scratch/git/.gitignore
if ! (sc qc ssh-agent | grep -q "START_TYPE         : 3   DEMAND_START"); then
  info configuring ssh-agent
  sudo sc config ssh-agent start= demand || die failed to configure ssh-agent
fi
