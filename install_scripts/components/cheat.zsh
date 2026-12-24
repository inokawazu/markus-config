source "${0:A:h:h}/common.zsh"
require curl bash
if [[ ! -x "$HOME/.local/bin/cht.sh" ]]; then
    (( CONFIG_INSTALL )) || skip 'cheat.sh is missing; use --install to download it.'
    download https://cht.sh/:cht.sh "$HOME/.local/bin/cht.sh"
    (( CONFIG_DRY_RUN )) || chmod +x "$HOME/.local/bin/cht.sh"
fi
if command -v zsh >/dev/null 2>&1; then
    if [[ ! -s "$HOME/.zsh.d/_cht" ]]; then
        (( CONFIG_INSTALL )) || skip 'cheat.sh completion is missing; use --install.'
        download https://cheat.sh/:zsh "$HOME/.zsh.d/_cht"
    fi
    managed_block "${ZDOTDIR:-$HOME}/.zshrc" '#' cheat 'typeset -U fpath; fpath=("$HOME/.zsh.d" $fpath)' 'fpath=(~/.zsh.d/ $fpath)'
fi
