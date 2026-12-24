#!/usr/bin/env zsh
set -uo pipefail

export CONFIG_ROOT=${0:A:h}
export CONFIG_DRY_RUN=0 CONFIG_INSTALL=0
typeset -a components
available=("$CONFIG_ROOT"/install_scripts/components/*.zsh(N:t:r))
assume_yes=0
usage() {
    cat <<'EOF'
Usage: ./setup.zsh [--yes] [--dry-run] [--install] [component ...]
Without components, select all. By default, confirm each component.
  --yes       Run selected components without prompting
  --dry-run   Preview changes without downloads or writes
  --install   Allow optional application/plugin installation
  --list      List available components
Missing prerequisites are reported and skipped; dependencies are never installed.
EOF
    print -- "Components: ${available[*]}"
}
for arg in "$@"; do
    case "$arg" in
        --yes) assume_yes=1 ;;
        --dry-run) export CONFIG_DRY_RUN=1 ;;
        --install) export CONFIG_INSTALL=1 ;;
        --list) print -l -- "${available[@]}"; exit 0 ;;
        --help|-h) usage; exit 0 ;;
        *)
            if (( ${available[(Ie)$arg]} )); then
                components+=("$arg")
            else
                print -u2 -- "Unknown argument: $arg"; usage; exit 2
            fi
            ;;
    esac
done
[[ $(uname -s) == Linux ]] || { print -u2 'Only Linux is supported.'; exit 1; }
(( ${#components} )) || components=("${available[@]}")
typeset -U components
failed=0
for component in "${components[@]}"; do
    if (( ! assume_yes && ! CONFIG_DRY_RUN )); then
        [[ -t 0 ]] || { print -u2 'Use --yes for noninteractive setup.'; exit 2; }
        read -q "reply?Set up $component? [y/N] "
        answer=$?
        print
        (( answer == 0 )) || continue
    fi
    print -- "== $component =="
    zsh "$CONFIG_ROOT/install_scripts/components/$component.zsh"
    result=$?
    if (( result == 77 )); then
        print -- "Skipped $component."
    elif (( result != 0 )); then
        print -u2 -- "Failed: $component"
        failed=1
    fi
done
exit "$failed"
