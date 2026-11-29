#!/usr/bin/env bash
# this file is sourced by pull.sh, so any functions or variables there are available here

# apt and dnf do not package pixi; the other managers install it from their list file
case "$DOTPKGMGR" in
  apt|dnf|none)
    if [[ "$DOTOS" == linux ]] && ! command -v pixi >/dev/null 2>&1; then
      info installing pixi
      curl -fsSL https://pixi.sh/install.sh | PIXI_BIN_DIR=~/.local/bin PIXI_NO_PATH_UPDATE=1 sh || die failed to install pixi
    fi
    ;;
esac
