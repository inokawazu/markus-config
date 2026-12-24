source "${0:A:h:h}/common.zsh"
require curl git
if ! command -v nvim >/dev/null 2>&1; then
    if [[ -x "$XDG_DATA_HOME/markus-config/nvim/bin/nvim" ]]; then
        log "Using $XDG_DATA_HOME/markus-config/nvim/bin/nvim"
    else
        (( CONFIG_INSTALL )) || skip 'Neovim is missing; use --install for a user-local release.'
        require tar mktemp
        case $(uname -m) in
            x86_64) architecture=x86_64 ;;
            aarch64) architecture=arm64 ;;
            *) skip 'No supported Neovim release for this architecture.' ;;
        esac
        version=v0.11.5
        target="$XDG_DATA_HOME/markus-config/nvim"
        [[ ! -e "$target" ]] || skip "Incomplete installation at $target; inspect it before retrying."
        [[ ! -e "$HOME/.local/bin/nvim" && ! -L "$HOME/.local/bin/nvim" ]] \
            || skip "$HOME/.local/bin/nvim already exists."
        log "Install Neovim $version -> $target"
        if (( ! CONFIG_DRY_RUN )); then
            mkdir -p -- "${target:h}" "$HOME/.local/bin"
            stage=$(mktemp -d "${target:h}/.nvim.XXXXXXXX")
            temporary_paths+=("$stage")
            download "https://github.com/neovim/neovim/releases/download/$version/nvim-linux-$architecture.tar.gz" "$stage/release.tar.gz"
            tar -xzf "$stage/release.tar.gz" -C "$stage"
            "$stage/nvim-linux-$architecture/bin/nvim" --version >/dev/null 2>&1 \
                || skip 'Neovim runtime prerequisites are missing or incompatible.'
            mv -- "$stage/nvim-linux-$architecture" "$target"
            ln -s -- "$target/bin/nvim" "$HOME/.local/bin/nvim"
        fi
        log 'Ensure ~/.local/bin is on PATH.'
    fi
fi
ensure_plug "$XDG_DATA_HOME/nvim/site/autoload/plug.vim"
# The shared Neovim config sources ~/.vimrc, so configure that first.
escaped=${CONFIG_ROOT//\\/\\\\}
escaped=${escaped// /\\ }
escaped=${escaped//|/\\|}
escaped=${escaped//\"/\\\"}
managed_block "$HOME/.vimrc" '"' vim "source $escaped/vim_settings.vim"
escaped=${CONFIG_ROOT//\\/\\\\}
escaped=${escaped//\"/\\\"}
managed_block "$XDG_CONFIG_HOME/nvim/init.lua" '--' nvim "dofile(\"$escaped/nvim/init.lua\")"
