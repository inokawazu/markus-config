source "${0:A:h:h}/common.zsh"
require tmux
managed_block "$HOME/.tmux.conf" '#' tmux "source-file ${(qq)CONFIG_ROOT}/tmux.conf" "source $CONFIG_ROOT/tmux.conf"
