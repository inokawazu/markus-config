# markus-config
This repo contains all my favorite configurations of various programs I personally use.

## Setup (Linux)

Requires Zsh. Clone this repository to its permanent location; the installed
configuration references files here.

```sh
zsh setup.zsh --list
zsh setup.zsh --dry-run --install
zsh setup.zsh zsh tmux                  # confirm each component
zsh setup.zsh --yes --install zsh cheat # optional downloads enabled
zsh setup.zsh --yes vim nvim julia      # configure existing installations
```

Without component names, all components are selected. `--yes` disables prompts;
`--dry-run` checks prerequisites and prints planned actions without writing files
or downloading anything. Preview cannot validate a not-yet-downloaded binary.

Missing prerequisites produce a warning and skip that component. Dependencies
are **never installed**, and setup never invokes sudo or a package manager.
An actual installation/configuration error returns a nonzero status; other
selected components still run. A skipped component alone is not an error.

| Component | Prerequisites | Optional installation with `--install` |
| --- | --- | --- |
| `zsh` | Zsh, Git; curl for download | Antigen 2.2.3 |
| `vim` | Vim, curl, Git | vim-plug |
| `nvim` | curl, Git; tar for installation | Neovim 0.11.5 and vim-plug |
| `tmux` | tmux | None |
| `julia` | Julia; Revise when configuring only | OhMyREPL, Revise, CodeTracking, PkgTemplates, LanguageServer |
| `cheat` | Bash, curl; Zsh for completion | cheat.sh and Zsh completion |

The installer also uses standard Linux utilities (awk, mktemp, cmp, coreutils).
Neovim installs only when absent, supports x86_64/aarch64, and checks the downloaded
binary can run before publishing it. It lives under
`${XDG_DATA_HOME:-~/.local/share}/markus-config/nvim`, with a symlink in
`~/.local/bin`. Put that directory on your PATH. Existing installations are not
automatically upgraded.

Configuration uses marked blocks, preserves surrounding content, and creates
`*.backup.*` files before changing existing files. Repeated runs leave identical
configuration untouched. Exact legacy source lines are migrated into blocks.
Malformed managed blocks cause a failure rather than overwriting the original.
Downloads use temporary files and are published only after successful transfer.
An overall run is not transactional: completed components remain installed if a
later component fails.

`ZDOTDIR`, `XDG_CONFIG_HOME`, and `XDG_DATA_HOME` are respected where applicable.
The shared Vim/Neovim configuration uses `~/.vimrc`. Existing shell/editor
configuration can download plugins when those applications start; `--install`
controls downloads performed by this installer.

The old scripts in `install_scripts/` delegate to this entry point and accept its
flags, for example `zsh install_scripts/install_nvim.zsh --yes`.

## Adding a component

1. Add `install_scripts/components/<name>.zsh` and source `common.zsh`, following
   the existing components.
2. Call `require` before any changes; use `skip` for unavailable prerequisites.
3. Use `managed_block` for config and `download` for downloads. Gate optional
   installations on `CONFIG_INSTALL`, and writes on `! CONFIG_DRY_RUN`.
4. Document its prerequisites here. Component files are discovered automatically;
   the filename becomes the command-line name.

Each component runs in its own strict-mode process, so failures cannot silently
fall through to later steps.

Run the isolated installer checks with:

```sh
python3 -m unittest discover -s tests -v
```

