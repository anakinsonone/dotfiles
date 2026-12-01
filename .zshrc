# Add deno completions to search path
# if [[ ":$FPATH:" != *":/home/akhilesh/.zsh/completions:"* ]]; then export FPATH="/home/akhilesh/.zsh/completions:$FPATH"; fi
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
source "${ZINIT_HOME}/zinit.zsh"

# Add in Powerlevel10k
zinit ice depth=1; zinit light romkatv/powerlevel10k

# Add in zsh plugins
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

# Load zsh-completions
fpath=(~/.zsh $fpath)
fpath=(/home/anakin/Downloads/zsh-claudecode-completion/ $fpath)
autoload -Uz compinit && compinit

zinit cdreplay -q

export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
# --no-use skips the slow automatic `nvm use default` (~2s); the default
# node is put on PATH directly instead. Assumes alias/default is a version number.
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" --no-use
path=("$NVM_DIR"/versions/node/v$(<"$NVM_DIR/alias/default")*/bin(N[-1]) $path)

#option to turn on auto-cd
# setopt AUTO_CD

#Load aliases
if [ -f ~/.zsh_aliases ]; then
. ~/.zsh_aliases
fi

# Keybindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups
setopt extended_history

#Go
path+=("/usr/local/go/bin")

#Obsidian
path+=("/usr/bin/obsidian")

#Flutter
path+=("/usr/local/flutter/bin")

# Rust
path+=("/home/akhilesh/.cargo/env")

path+=("/home/akhilesh/.local/bin")

#OpenAI API Key
# export OPENAI_API_KEY=$(< $HOME/Documents/secrets/open_api.txt)

export PATH

export EDITOR="nvim"

QT_QPA_PLATFORM=wayland
ANKI_WAYLAND=1

# Setting the starship prompt
# eval "$(starship init zsh)"
# source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme

# Completin stylings
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Shell integrations
eval "$(fzf --zsh)"
eval "$(zoxide init --cmd cd zsh)"

# eval ssh for git
# eval "$(ssh-agent -s)"
# ssh-add ~/.ssh/git-hypr-arch

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
# . "/home/akhilesh/.deno/env"

# bun completions
[ -s "/home/anakin/.bun/_bun" ] && source "/home/anakin/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# pnpm
export PNPM_HOME="/home/anakin/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
[ -f /opt/miniconda3/etc/profile.d/conda.sh ] && source /opt/miniconda3/etc/profile.d/conda.sh

# go bin (xdg_home)
path+=("$HOME/go/bin")

# Productivity corner
declare -A pomo_options
pomo_options["work"]="45"
pomo_options["break"]="10"

pomodoro () {
  if [ -n "$1" -a -n "${pomo_options["$1"]}" ]; then
  val=$1
  echo $val | lolcat
  timer ${pomo_options["$val"]}m
  spd-say "'$val' session done"
  fi
}

# Generated for envman. Do not edit.
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"


# Added by Antigravity CLI installer
export PATH="/home/anakin/.local/bin:$PATH"
export ANDROID_AVD_HOME=$HOME/.config/.android/avd
export QT_QPA_PLATFORM=xcb
export ANDROID_HOME=$HOME/Android/Sdk
