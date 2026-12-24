source "${0:A:h:h}/common.zsh"
require zsh
if [[ ! -s "$HOME/.antigen.zsh" ]]; then
    (( CONFIG_INSTALL )) || skip 'Antigen is missing; use --install to download it.'
    require curl git
    download https://raw.githubusercontent.com/zsh-users/antigen/v2.2.3/bin/antigen.zsh "$HOME/.antigen.zsh"
fi
require git
content=''
for file in antigen.zsh aliases.zsh env_variables.zsh key_bindings.zsh; do
    content+="source ${(q)CONFIG_ROOT}/${file}"$'\n'
done
managed_block "${ZDOTDIR:-$HOME}/.zshrc" '#' zsh "${content%$'\n'}"
