#!/usr/bin/env bash
# --yes sets DOTYES=1, which answers every prompt here without asking

# True if the user answers yes to prompt $1 (default "(y/n) ")
confirm() {
  local prompt="${1:-(y/n) }" yn
  if [[ "$DOTYES" == 1 ]]; then
    echo "${prompt}y (--yes)"
    return 0
  fi
  read -p "$prompt" yn
  [[ "$yn" == [Yy]* ]]
}

# Shows $1 and waits for Enter
pause() {
  local DUMMY
  [[ "$DOTYES" == 1 ]] && return 0
  read -p "$1" DUMMY
}
