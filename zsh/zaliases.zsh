# ════════════════════════════════════════════════════════════════════════
# Linux-only

if [[ "${DOTFILES_OS:-}" == "Linux" ]]; then
	# Pacman
	alias paci='sudo pacman -S'
	alias pacu='sudo pacman -Syu'
	alias pacuw='sudo pacman -Syuw'
	alias pacc='paccache -rk 1 && paccache -ruk0 && sudo pacman -Rns $(pacman -Qtdq)'

	alias open='xdg-open'

	# Notifications
	dnd() {
		dunstctl set-paused toggle
		if dunstctl is-paused --exit-code; then
			echo "DND activated"
		else
			echo "DND deactivated"
		fi
	}
elif [[ "${DOTFILES_OS:-}" != "OSX" ]]; then
	echo "DOTFILES_OS is unset"
fi

# ════════════════════════════════════════════════════════════════════════
# Terminal: better defaults

# https://unix.stackexchange.com/questions/148545/why-does-sudo-ignore-aliases
alias sudo='sudo '
alias watch='watch -c '

alias resource='exec zsh'

alias cal='cal --monday'
alias calc='bc --quiet --mathlib'
alias diff='diff --ignore-all-space --unified --color=auto'
alias df='df -hT'
alias du='du --human-readable'
alias grep='grep --color=auto'
alias imv='imv-dir'
alias not='\rg --smart-case -v'
alias pgrep='pgrep -il'
alias vim='nvim'
alias top='htop'
alias c='\cat'
alias cat='bat'
alias fd='fd --hidden'
alias oc='opencode'
alias wr='wormhole receive'
alias ws='wormhole send'
# Safe ops. Ask the user before doing anything destructive (interactive only).
if [[ -o interactive ]]; then
	alias cp='cp -i'
	alias ln='ln -i'
	alias mv='mv -i'
fi
# eza
alias ls='eza --icons=auto --color=auto --group-directories-first'
alias ll='eza --icons=auto --color=auto --group-directories-first -l'
alias la='eza --icons=auto --color=auto --group-directories-first -a'
alias lsd='eza --icons=auto --color=auto -D'
alias lla='eza --icons=auto --color=auto --group-directories-first -la'
alias laa='eza --icons=auto --color=auto --group-directories-first -la'

# Nicer help texts with bat
alias -g -- -h='-h 2>&1 | bat --language=help --style=plain'
alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'

alias q='exit'

command_exists() {
	type "$1" &> /dev/null ;
}

# Start a program but immediately disown it and detach it from the terminal
function runfree() {
	"$@" > /dev/null 2>&1 & disown
}
function restart() {
	killall $1 && runfree $1
}
alias rewall='pkill --full --signal HUP --require-handler wallpapered'

set-title() {
	print -rn -- $'\e]2;'"$1"$'\e\\'
}

# ════════════════════════════════════════════════════════════════════════

# Don't interpret brackets in arguments as glob patterns.
alias bundle='noglob bundle'
alias rake='noglob rake'
alias rails='noglob rails'
# Same for refspec characters (^, @, ~)
alias git='noglob git'
# Allows using parenthesis without escaping
alias man='noglob man'

# ════════════════════════════════════════════════════════════════════════

alias docclean='docker ps -aq | xargs -I "{}" bash -c "docker rm --force {}"'

# Using git prune-branches for now...
# Cleans branches that were tracking a remote that has been deleted
# alias _gitpruneo='git remote prune origin || true'
# alias gitbclean="_gitpruneo && git branch -r | awk '{print \$1}' | \egrep -v -f /dev/fd/0 <(git branch -vv | \grep origin) | awk '{print \$1}' | xargs git branch -D"

alias gr='git revisa'
# Go to the root of git directory
groot() {
	if git_root=$(git rev-parse --show-toplevel 2>/dev/null); then
		pushd "${git_root}"
	fi
}
gc() {
	git clone "$1" && cd "$(basename "$1" .git)"
}
git-recent-stats() {
	local count=${1:-5}
	echo "------------------------"
	for commit in $(git rev-list -n $count HEAD); do
		git show --no-patch --format="Commit: %h%nMessage: %s" "$commit"
		git show --shortstat --format="" "$commit" | tail -n1
		echo "------------------------"
	done
}

untilok() { until "$@"; do :; done }
untilfail() { while "$@"; do :; done }

palette() {
	local -a colors
	for i in {000..255}; do
		# colors+=("%F{$i}$i%f")
		colors+=("%K{$i}  %k%F{$i}$i%f")
	done
	print -cP $colors
}

h() {
	cd ~/$1
}
_h() {
	_files -W $HOME -/
}
compdef _h h

tempe () {
	cd "$(mktemp -d)"
	chmod -R 0700 .
	if [[ $# -eq 1 ]]; then
		\mkdir -p "$1"
		cd "$1"
		chmod -R 0700 .
	fi
}

sbr() {
	local dir="${1:+$(realpath "$1")}"
	dir="${dir:-$(pwd)}"
	subl --command 'sbr_bulk_rename_in_dir {"dirs": ["'"$dir"'"]}'
}

# ════════════════════════════════════════════════════════════════════════
# fzf niceties and tools

# ff = fzf with file preview
alias ff="fzf --preview 'bat --style=numbers --color=always {}'"

# ripgrep with preview, open selected matches in sublime
rgp() {
	rg -o --vimgrep "$@" | awk -F: '{print $1":"$2}' | fzf -m --delimiter=: --preview "fzf-bat-preview {1} {2}" --preview-window='right:70%' | xargs subl
}

awsp() {
	[[ ! -f ~/.aws/config ]] && echo "No aws config file found" && return 1

	# Use fzf for profile selection, aws CLI is VERY slow so just grep the config
	selected_profile=$(rg profile ~/.aws/config | awk '{print substr($2, 1, length($2)-1)}' | fzf --query ${1:-""} -1 --prompt="AWS Profile: ")

	if [ "$selected_profile" ]; then
		export AWS_PROFILE="$selected_profile"
	else
		echo "Unsetting profile"
		unset AWS_PROFILE
	fi
}

awsr() {
	local region=$(echo "eu-south-2\neu-west-1\nus-east-1" | fzf --query ${1:-""} -1 --bind=enter:replace-query+print-query)
	if [ "$region" ]; then
		export AWS_REGION="$region"
	fi
}

# Logs in to AWS with SSO, then use credential helper to log into Docker
# Uses AWS_PROFILE from environment or defaults to 'dev-read', exporting it at the end
# Uses AWS_REGION or the default region configured for the profile if unset
awsl() {
	local profile="${AWS_PROFILE:-dev-read}"
	export AWS_PROFILE="$profile"

	{
		aws sso login

		local account_id=$(aws sts get-caller-identity --query Account --output text)
		local region=${AWS_REGION:-$(aws configure get region)}

		aws ecr get-login-password --region ${region} | docker login --username AWS --password-stdin "${account_id}.dkr.ecr.${region}.amazonaws.com"
	} >/dev/null &
}

pskill() {
	ps -e -o pid,ruser=RealUser,comm=Command,args=Args | fzf \
		--bind 'ctrl-r:reload(ps -e -o pid,ruser=RealUser,comm=Command,args=Args),enter:execute(kill {2})+reload(ps -e -o pid,ruser=RealUser,comm=Command,args=Args)' \
		--header 'Press CTRL-R to reload
		' \
		--header-lines=1 \
		--height=50
}

notes() {
	local notes_dir=~/notes
	local query="${1:-""}"

	local result
	result=$(fd -0 . "$notes_dir" | ff --multi --delimiter '/' --with-nth -1 --read0 --select-1 --exit-0 --print-query --query "$query")
	local fzf_exit=$?

	# --print-query makes fzf always emit the query as the first line,
	# followed by any selected files
	local query_used selected_files
	query_used=$(printf '%s\n' "$result" | head -1)
	selected_files=$(printf '%s\n' "$result" | tail -n +2)

	if [[ -n "$selected_files" ]]; then
		printf '%s\n' "$selected_files" | xargs subl
	elif [[ $fzf_exit -ne 130 && -n "$query_used" ]]; then
		# No match selected, not cancelled (130 = Ctrl-C / Esc)
		local filepath="$notes_dir/$query_used"
		printf "File '%s' does not exist, create? [Y/n] " "$query_used"
		local answer
		read -r answer </dev/tty
		if [[ "$answer" != "n" && "$answer" != "N" ]]; then
			subl "$filepath"
		fi
	fi
}

nagf() {
	results=$(nag ls | fzf -0 --multi --with-nth 2.. --delimiter '\t' --query "$*" --preview 'nag show {1}' --preview-window down:60%:wrap)
	if [[ -n "$results" ]]; then
		nag ack <<< "$results"
	else
		echo "no nag selected/found"
	fi
}

# cd to another worktree of the current repo (fzf-powered)
wt() {
	local gitdir
	gitdir=$(git rev-parse --git-common-dir 2>/dev/null) || { echo "not in a git repo"; return 1 }
	gitdir=${gitdir:A}
	local root=${gitdir:h}

	# porcelain records are blank-line separated; the bare repo is not a target
	local -a paths
	paths=(${(f)"$(git worktree list --porcelain |
		awk '/^worktree /{p = substr($0, 10)} /^bare$/{p = ""} !NF{if (p) print p; p = ""} END{if (p) print p}')"})

	local here=$(git rev-parse --show-toplevel 2>/dev/null)
	local p
	local -a lines
	for p in $paths; do
		[[ $p == $here ]] && continue
		lines+=("$p"$'\t'"${${p#$root/}:-${p:t}}")
	done

	# git refuses to remove a dirty or locked worktree, so surface its complaint
	# in the header rather than tearing down the picker. It also refuses any
	# worktree with submodules; force only once status shows nothing to lose.
	# Parens would be read back as action syntax; strip them.
	local -x WT_GIT_DIR=$gitdir
	local remove='transform:name={2}; ok=
		if err=$(git --git-dir="$WT_GIT_DIR" worktree remove {1} 2>&1); then ok=1
		elif [[ $err == *submodules* && -z $(git -C {1} status --porcelain --ignore-submodules=none) ]] &&
			err=$(git --git-dir="$WT_GIT_DIR" worktree remove --force {1} 2>&1); then ok=1
		fi
		if [[ -n $ok ]]; then
			echo "exclude+change-header(removed $name)"
		else
			echo "change-header($(printf "%s" "$err" | tr -d "()" | tr "\n" " "))"
		fi'

	local selected
	selected=$(print -l -- $lines | fzf --select-1 --exit-0 --query "$*" \
		--delimiter '\t' --with-nth 2 \
		--header 'ctrl-d: git worktree remove' \
		--bind "ctrl-d:$remove" \
		--preview 'git -C {1} -c color.status=always status -sb; echo; git -C {1} log --oneline -15 --color=always' \
		--preview-window down:60%)

	if [[ -n "$selected" ]]; then
		local dir=${selected%%$'\t'*} name=${selected#*$'\t'}
		echo "switching to $name"
		cd "$dir"
	else
		echo "no worktree selected/found"
	fi
}

_wt_widget() {
    BUFFER='wt'
    CURSOR=$#BUFFER
    zle accept-line
}
zle -N _wt_widget
bindkey '^[w' _wt_widget  # alt+w

# pick a mise task with fzf, showing descriptions dimmed but matching on names only
_mise_pick_task() {
	mise tasks ls --all --json \
		| jq -r '(map(.name | length) | max) as $w | .[]
			| if (.description // "") == "" then .name
			else .name + (" " * ($w - (.name | length)) // "") + "  \u001b[2m" + .description + "\u001b[0m" end' \
		| fzf -1 -0 --ansi --nth 1 --accept-nth 1 --query "$1"
}

# run mise task (fzf-powered)
mr() {
	local task
	task=$(_mise_pick_task "${1:-}")
	if [[ -n "$task" ]]; then
		set-title "mise: $task"
		mise run "$task" "${@:2}"
	else
		echo "no task selected/found"
	fi
}

_mr_widget() {
    BUFFER='mr'
    CURSOR=$#BUFFER
    zle accept-line
}
zle -N _mr_widget
bindkey '^[m' _mr_widget  # alt+m

# put mise task in zsh prompt (fzf-powered)
mrr() {
	local task
	task=$(_mise_pick_task "$*")
	if [[ -n "$task" ]]; then
		set-title "mise: $task"
		print -z "mise run $task -- "
	else
		echo "no task selected/found"
	fi
}

_mrr_widget() {
    BUFFER='mrr'
    CURSOR=$#BUFFER
    zle accept-line
}
zle -N _mrr_widget
bindkey '^[[161;5u' _mrr_widget  # ctrl+¡

# ════════════════════════════════════════════════════════════════════════
# K8s

if command_exists kubectl; then
	alias k='kubecolor'
	alias kubectl='kubecolor'
	alias kx='kubectx'
	# alias kn='kubens'
	# okto-friendly
	kn() {
		if kubectl get namespaces -o name --request-timeout=3s >/dev/null 2>&1; then
			kubens "$@"
			return
		fi

		local ctx cache ns
		ctx=$(kubectl config current-context) || return 1
		cache="$HOME/.kube/ns-cache/$ctx"

		if [ "$#" -gt 0 ]; then
			ns="$1"
		elif command -v fzf >/dev/null; then
			ns=$(cat "$cache" 2>/dev/null | fzf --prompt='namespace> ' --print-query --height=~40% | tail -1)
		else
			printf "Namespace: "
			read -r ns
		fi

		kubectl config set-context --current --namespace="$ns" || return 1

		mkdir -p "${cache%/*}"
		grep -qxF "$ns" "$cache" 2>/dev/null || echo "$ns" >> "$cache"
	}
	compdef kubecolor=kubectl

	merge-kubeconfigs() {
		files=$(printf "%s:" ~/.kube/configs/*.yaml)
		files=${files%:}

		KUBECONFIG="$files" kubectl config view --flatten > ~/.kube/config
	}
fi

# ════════════════════════════════════════════════════════════════════════
# Media

alias yt-dlp="yt-dlp --downloader aria2c --output '%(title)s.%(ext)s' --restrict-filenames"
dl() { tv --no-auto -d "$*" }
ytmp3() { yt-dlp --extract-audio --audio-format mp3 "$*" }
music() {
	mpc play -q
	ncmpcpp -q 2>/dev/null
	mpc pause -q
}
alias lofi="mpv --volume=40 --really-quiet 'https://live.hunter.fm/lofi_low'"

# ════════════════════════════════════════════════════════════════════════

[[ -f ~/.zaliases.local ]] && source ~/.zaliases.local
