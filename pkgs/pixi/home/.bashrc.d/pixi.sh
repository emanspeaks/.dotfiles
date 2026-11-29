#!/usr/bin/env bash
command -v pixi >/dev/null 2>&1 || return 0
eval "$(pixi completion --shell "${DOTSHELL:-bash}")"
if [ ! -f .envrc ]; then
  if [ -f pixi.toml ] || ([ -f pyproject.toml ] && grep -q "^\[tool.pixi" pyproject.toml); then
    eval "$(pixi shell-hook --shell "${DOTSHELL:-bash}")"
  fi
fi
