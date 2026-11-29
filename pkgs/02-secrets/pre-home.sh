#!/usr/bin/env bash
# this file is sourced by pull.sh, so any functions or variables there are available here

# ssh refuses private keys and a config that others can read or write
if [ -d "$SECRETSDIR/plaintext/.ssh" ]; then
  info setting permissions for ssh private keys
  if [[ "$DOTOS" != windows ]]; then
    mkdir -p ~/.ssh
    chmod 700 ~/.ssh "$SECRETSDIR/plaintext/.ssh"
    [ -f "$SECRETSDIR/plaintext/.ssh/config" ] && chmod 600 "$SECRETSDIR/plaintext/.ssh/config"
  fi
  # shellcheck disable=SC2168
  local key privkey
  for key in "$SECRETSDIR/plaintext/.ssh/"*.pub; do
    privkey="${key%.pub}"
    if [ -f "$privkey" ]; then
      if [[ "$DOTOS" == windows ]]; then
        # Remove inheritance and keep current permissions as explicit ones
        icacls "$privkey" //inheritance:d
        icacls "$privkey" //remove "Everyone"
        icacls "$privkey" //remove "BUILTIN\\Users"
        icacls "$privkey" //remove "NT AUTHORITY\\Authenticated Users"
        icacls "$privkey" //grant $(whoami):RW
      else
        chmod 600 "$privkey"
      fi
    fi
  done
fi
