# Setup fzf
# ---------
if ! command -v fzf 1> /dev/null; then
  echo 'WARNING: fzf not found, maybe check brew installed it?'
fi

source <(fzf --zsh)

bindkey '^F' fzf-file-widget

