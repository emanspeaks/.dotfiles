#!/usr/bin/env bash
# this file is sourced by pull.sh, so any functions or variables there are available here

# Windows gets fnm in pre-userprofile.sh and the Macs from the nix file;
# no Linux distro packages it
if [[ "$DOTOS" == linux ]] && ! command -v fnm >/dev/null 2>&1; then
  info installing fnm
  curl -fsSL https://fnm.vercel.app/install | bash -s -- --install-dir ~/.local/bin --skip-shell || die failed to install fnm
fi
