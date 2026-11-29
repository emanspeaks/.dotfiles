#!/usr/bin/env bash
# eval "$(direnv hook bash)"

command -v direnv >/dev/null 2>&1 || return 0
# the manual hook below works around MSYS2 path problems; everywhere else use the stock one
if [ -z "$MSYSTEM" ] || [ -z "$BASH_VERSION" ]; then
  eval "$(direnv hook "${DOTSHELL:-bash}")"
  return 0
fi

export _DIRENV_PATH="$(command -v direnv)"

# manual direnv hook that fixes slash problems
# see https://github.com/direnv/direnv/issues/343#issuecomment-398868227
# allow PS1 changes
# see https://github.com/direnv/direnv/issues/1381
_direnv_hook() {
  local previous_exit_status=$?;
  trap -- '' SIGINT;
  export _DIRENV_LAST_PS1="$PS1"
  export _DIRENV_LAST_PATH="$PATH"
  export DIRENV_PS1="$PS1"

  export DIRENV_ALIAS="$(declare -p BASH_ALIASES)"
  #echo $DIRENV_ALIAS

  eval "$("$_DIRENV_PATH" export bash)";

  [[ "$PATH" != "$_DIRENV_LAST_PATH" ]] && export PATH="$(echo $PATH | /usr/bin/sed -E 's/C:/\/c/g' | /usr/bin/sed -E 's/\\/\//g' | /usr/bin/sed -E 's/;/:/g')"
  [[ "$DIRENV_PS1" != "$_DIRENV_LAST_PS1" ]] && export PS1="${DIRENV_PS1}"

  unalias -a
  #echo $DIRENV_ALIAS
  eval "$(echo "$DIRENV_ALIAS" | sed 's/^declare -A/declare -gA/')"

  trap - SIGINT;
  return $previous_exit_status;
};

add_prompt_cmd _direnv_hook
