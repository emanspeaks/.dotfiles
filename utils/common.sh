#!/usr/bin/env bash
export DOTFILES=${DOTFILES:-$(dot-whereami)}
# echo $DOTFILES
. "$DOTFILES/utils/bootstrap.sh"
. "$DOTFILES/exports.sh"
export DOTUTILS="$DOTFILES/utils"

. "$DOTUTILS/ansi.sh"
. "$DOTUTILS/helpers.sh"
