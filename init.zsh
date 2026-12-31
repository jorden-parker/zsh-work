# Load zsh-work functions without overriding existing shell configuration.
() {
  emulate -L zsh
  setopt extended_glob

  local script_path="${(%):-%x}"
  local root="${script_path:A:h}"
  local fn_dir="$root/functions"
  [[ -d "$fn_dir" ]] || return 0

  if (( ${fpath[(Ie)$fn_dir]} == 0 )); then
    fpath+=("$fn_dir")
  fi

  local fn_file fn_name comp_name
  for fn_file in "$fn_dir"/*(N-.); do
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
}
