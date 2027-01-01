# Load zsh-work functions without overriding existing shell configuration.
if [ -z "${ZSH_VERSION:-}" ]; then
  printf '%s\n' "zsh-work: init.zsh must be sourced from zsh (current shell is not zsh)." >&2
  return 1 2>/dev/null || exit 1
fi

() {
  local _zw_psubst=0
  [[ -o prompt_subst ]] && _zw_psubst=1
  emulate -L zsh
  setopt extended_glob null_glob no_local_traps

  local script_path="${(%):-%x}"
  local root="${script_path:A:h}"
  local fn_dir="$root/functions"
  [[ -d "$fn_dir" ]] || return 0

  if (( ${fpath[(Ie)$fn_dir]} == 0 )); then
    fpath+=("$fn_dir")
  fi

  local fn_file fn_name comp_name
  for fn_file in "$fn_dir"/*; do
    [[ -f "$fn_file" ]] || continue
    fn_name="${fn_file:t}"
    [[ "$fn_name" == .* || "$fn_name" == _* || "$fn_name" == README* ]] && continue

    # Never override an existing alias or function already defined by the user.
    if (( ! $+aliases[$fn_name] && ! $+functions[$fn_name] )); then
      autoload -Uz "$fn_name"

      # If compinit already ran earlier in .zshrc, register matching completion too.
      comp_name="_$fn_name"
      if (( $+functions[compdef] )) && [[ -f "$fn_dir/$comp_name" ]] && (( ! $+functions[$comp_name] )) && (( ! $+_comps[$fn_name] )); then
        autoload -Uz "$comp_name"
        compdef "$comp_name" "$fn_name"
      fi
    fi
  done

  # Enable the work statusline in interactive shells unless disabled or a custom prompt is already set.
  if [[ -o interactive ]] && [[ -f "$fn_dir/_zw-statusline" ]]; then
    # Reload internal statusline engine cleanly when init.zsh is re-sourced in an active shell.
    (( $+functions[_zw-statusline] )) && unfunction _zw-statusline 2>/dev/null || true
    autoload -Uz _zw-statusline
    _zw-statusline auto-init "$_zw_psubst"
  fi
}
