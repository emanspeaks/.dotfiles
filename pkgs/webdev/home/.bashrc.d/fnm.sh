if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --use-on-cd --shell "${DOTSHELL:-bash}")"
  eval "$(fnm completions --shell "${DOTSHELL:-bash}")"
fi
