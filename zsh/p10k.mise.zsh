# Powerlevel10k prompt segments for mise
# Adapted from https://github.com/romkatv/powerlevel10k/issues/2212

() {
  function prompt_mise() {
    # Find mise config file for cache invalidation
    local cfg_file=
    _p9k_upglob 'mise.toml|mise.local.toml' -.
    local -i upglob_result=$?
    if (( upglob_result )); then
      local dir=$_p9k__parent_dirs[$upglob_result]
      # Find which file exists
      for cfg_file in $dir/mise.toml $dir/mise.local.toml; do
        [[ -f $cfg_file ]] && break
        cfg_file=
      done
    fi
    [[ -z $cfg_file ]] && return

    # Invalidate on config stat, plus mise's own env fingerprint.
    if ! _p9k_cache_stat_get "$0 $__MISE_DIFF" "$cfg_file"; then
      local mise_output
      mise_output="$(mise ls --current --project 2>/dev/null)"
      local -i mise_status=$?
      if (( mise_status == 0 )); then
        local -a plugins
        local line
        for line in ${(f)mise_output}; do
          local parts=(${=line})
          [[ ${#parts} -ge 2 ]] && plugins+=("$parts[1] $parts[2]")
        done
        _p9k_cache_stat_set "${plugins[@]}"
      else
        _p9k__cache_val=()
      fi
    fi

    # Use cached results directly
    [[ ${#_p9k__cache_val} -eq 0 ]] && return

    local plugin
    for plugin in $_p9k__cache_val; do
      local parts=(${(@s/ /)plugin})
      [[ ${#parts} -lt 2 ]] && continue
      local tool=${parts[1]}
      local version=${parts[2]}
      [[ -n $version ]] || continue
      # Extract just the tool name for the state:
      # 1. Get basename after last "/" (handles "github:user/tool" -> "tool")
      # 2. Replace ":" with "_" to create valid zsh identifiers
      # Do it in steps to avoid chained expansion that triggers "unrecognized modifier" error
      local tool_base="${tool:t}"
      local tool_clean="${tool_base//:/_}"
      # also replace "-" as env vars can't have dashes
      tool_clean="${tool_clean//-/_}"
      local state="${(U)tool_clean}"
      # Trim noisy versions
      local pat=$POWERLEVEL9K_MISE_VERSION_PATTERN[$state]
      if [[ -n $pat ]]; then
        local -a match mbegin mend
        [[ $version == ${~pat} ]] && version=$match[1]
      fi
      p10k segment -r -i "${state}_ICON" -s $state -t "$version"
    done
  }

  # The values are extended globs whose first backreference is the version to display.
  typeset -gA POWERLEVEL9K_MISE_VERSION_PATTERN=(
    ELIXIR      '(#b)([0-9.]##)-otp*'    # 1.20.2-otp-29          -> 1.20.2
    JAVA        '(#b)*-([0-9.]##)*'      # temurin-25.0.3+9.0.LTS -> 25.0.3
    DOTNET      '(#b)([0-9]##.[0-9]##)*' # 9.0.104                -> 9.0
    ANDROID_CLI '(#b)([0-9]##.[0-9]##)*' # 1.1.16717390           -> 1.1
  )

  # Colors (default)
  typeset -g POWERLEVEL9K_MISE_FOREGROUND=0
  typeset -g POWERLEVEL9K_MISE_BACKGROUND='#dcdcd6'
  # Built-in icons without their trailing space; a question mark for tools p10k has no icon for.
  typeset -g POWERLEVEL9K_MISE_VISUAL_IDENTIFIER_EXPANSION='${${P9K_VISUAL_IDENTIFIER% }:-}'

  typeset -g POWERLEVEL9K_MISE_RUBY_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_RUBY_BACKGROUND='#af0000'
  typeset -g POWERLEVEL9K_MISE_RUBY_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_PYTHON_FOREGROUND='#FFD43B'
  typeset -g POWERLEVEL9K_MISE_PYTHON_BACKGROUND='#4B8BBE'
  # typeset -g POWERLEVEL9K_MISE_PYTHON_VISUAL_IDENTIFIER_EXPANSION='⭐'

  typeset -g POWERLEVEL9K_MISE_GO_FOREGROUND=0
  typeset -g POWERLEVEL9K_MISE_GO_BACKGROUND='#00add8'
  typeset -g POWERLEVEL9K_MISE_GO_VISUAL_IDENTIFIER_EXPANSION='󰟓'

  typeset -g POWERLEVEL9K_MISE_NODE_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_NODE_BACKGROUND='#339933'
  # typeset -g POWERLEVEL9K_MISE_NODEJS_VISUAL_IDENTIFIER_EXPANSION='⭐'

  typeset -g POWERLEVEL9K_MISE_ERLANG_FOREGROUND='#ffffff'
  typeset -g POWERLEVEL9K_MISE_ERLANG_BACKGROUND='#af0000'

  typeset -g POWERLEVEL9K_MISE_ELIXIR_FOREGROUND='#5f005f'
  typeset -g POWERLEVEL9K_MISE_ELIXIR_BACKGROUND='#ffffff'

  typeset -g POWERLEVEL9K_MISE_DOTNET_FOREGROUND='#ffffff'
  typeset -g POWERLEVEL9K_MISE_DOTNET_BACKGROUND='#512bd4'

  typeset -g POWERLEVEL9K_MISE_JAVA_FOREGROUND='#ed8b00'
  typeset -g POWERLEVEL9K_MISE_JAVA_BACKGROUND='#007396'

  typeset -g POWERLEVEL9K_MISE_FLUTTER_FOREGROUND=0
  typeset -g POWERLEVEL9K_MISE_FLUTTER_BACKGROUND='#5fd7ff'
  typeset -g POWERLEVEL9K_MISE_FLUTTER_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_PNPM_FOREGROUND='#ffaf00'
  typeset -g POWERLEVEL9K_MISE_PNPM_BACKGROUND='#5f5f5f'
  typeset -g POWERLEVEL9K_MISE_PNPM_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_ANDROID_CLI_FOREGROUND=0
  typeset -g POWERLEVEL9K_MISE_ANDROID_CLI_BACKGROUND='#00af5f'
  typeset -g POWERLEVEL9K_MISE_ANDROID_CLI_VISUAL_IDENTIFIER_EXPANSION='󰀲'

  typeset -g POWERLEVEL9K_MISE_HUGO_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_HUGO_BACKGROUND='#ff0087'
  typeset -g POWERLEVEL9K_MISE_HUGO_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_LUA_LANGUAGE_SERVER_FOREGROUND='#ffffff'
  typeset -g POWERLEVEL9K_MISE_LUA_LANGUAGE_SERVER_BACKGROUND='#000087'
  typeset -g POWERLEVEL9K_MISE_LUA_LANGUAGE_SERVER_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_DENO_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_DENO_BACKGROUND=0
  typeset -g POWERLEVEL9K_MISE_DENO_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_HTTP_HTMX_FOREGROUND='#3d72d7'
  typeset -g POWERLEVEL9K_MISE_HTTP_HTMX_BACKGROUND=15
  typeset -g POWERLEVEL9K_MISE_HTTP_HTMX_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_HYPERFINE_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_HYPERFINE_BACKGROUND=0
  typeset -g POWERLEVEL9K_MISE_HYPERFINE_VISUAL_IDENTIFIER_EXPANSION='󰓅'

  typeset -g POWERLEVEL9K_MISE_CHARTMUSEUM_FOREGROUND='#ffffff'
  typeset -g POWERLEVEL9K_MISE_CHARTMUSEUM_BACKGROUND='#005fd7'
  typeset -g POWERLEVEL9K_MISE_CHARTMUSEUM_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_WATCHEXEC_VISUAL_IDENTIFIER_EXPANSION='🦀'

  typeset -g POWERLEVEL9K_MISE_PROTOC_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_PROTOC_BACKGROUND='#005fff'
  typeset -g POWERLEVEL9K_MISE_PROTOC_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_PROMTOOL_FOREGROUND=15
  typeset -g POWERLEVEL9K_MISE_PROMTOOL_BACKGROUND='#E6522C'
  typeset -g POWERLEVEL9K_MISE_PROMTOOL_VISUAL_IDENTIFIER_EXPANSION=''

  typeset -g POWERLEVEL9K_MISE_HELM_FOREGROUND='#0F1689'
  typeset -g POWERLEVEL9K_MISE_HELM_BACKGROUND=15
  typeset -g POWERLEVEL9K_MISE_HELM_VISUAL_IDENTIFIER_EXPANSION=''
}
