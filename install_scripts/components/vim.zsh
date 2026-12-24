source "${0:A:h:h}/common.zsh"
require vim curl git
ensure_plug "$HOME/.vim/autoload/plug.vim"
escaped=${CONFIG_ROOT//\\/\\\\}
escaped=${escaped// /\\ }
escaped=${escaped//|/\\|}
escaped=${escaped//\"/\\\"}
managed_block "$HOME/.vimrc" '"' vim "source $escaped/vim_settings.vim"
