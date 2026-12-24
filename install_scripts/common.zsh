set -euo pipefail
: ${CONFIG_ROOT:=${${(%):-%N}:A:h:h}}
: ${CONFIG_DRY_RUN:=0}
: ${CONFIG_INSTALL:=0}
: ${XDG_CONFIG_HOME:=$HOME/.config}
: ${XDG_DATA_HOME:=$HOME/.local/share}

log() { print -r -- "$*"; }
warn() { print -ru2 -- "Warning: $*"; }
skip() { warn "$*"; exit 77; }
require() {
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || skip "Missing prerequisite '$cmd'; no dependencies were installed."
    done
}
typeset -a temporary_paths=()
cleanup() {
    local item
    for item in "${temporary_paths[@]}"; do
        rm -rf -- "$item"
    done
}
trap cleanup EXIT ZERR
trap 'exit 130' INT
trap 'exit 143' TERM

# Download beside the destination and rename only after a successful transfer.
download() {
    local url=$1 destination=$2 temp
    require curl mktemp
    log "Download $url -> $destination"
    (( CONFIG_DRY_RUN )) && return 0
    mkdir -p -- "${destination:h}"
    temp=$(mktemp "${destination}.tmp.XXXXXXXX")
    temporary_paths+=("$temp")
    curl --fail --location --silent --show-error --retry 3 \
        --connect-timeout 15 --max-time 300 "$url" -o "$temp"
    [[ -s "$temp" ]]
    mv -- "$temp" "$destination"
}

# Preserve user content, replace our block, and migrate exact legacy lines.
managed_block() {
    local destination=$1 comment=$2 id=$3 content=$4 legacy=${5:-$4} temp begin end
    require awk mktemp cmp
    begin="$comment >>> markus-config:$id >>>"
    end="$comment <<< markus-config:$id <<<"
    log "Configure $destination ($id)"
    (( CONFIG_DRY_RUN )) && return 0
    # Follow existing symlinks rather than replacing the user's link.
    if [[ -L "$destination" ]]; then
        require readlink
        destination=$(readlink -f -- "$destination") || return 1
    fi
    mkdir -p -- "${destination:h}"
    temp=$(mktemp "${destination}.tmp.XXXXXXXX")
    temporary_paths+=("$temp")
    if [[ -f "$destination" ]]; then
        MARKUS_BEGIN="$begin" MARKUS_END="$end" MARKUS_CONTENT="$content" MARKUS_LEGACY="$legacy" \
        awk '
            function block() {
                print ENVIRON["MARKUS_BEGIN"]
                print ENVIRON["MARKUS_CONTENT"]
                print ENVIRON["MARKUS_END"]
            }
            BEGIN {
                n = split(ENVIRON["MARKUS_LEGACY"], lines, "\n")
                for (i = 1; i <= n; i++) legacy[lines[i]] = 1
            }
            $0 == ENVIRON["MARKUS_BEGIN"] {
                if (inside || seen) exit 2
                inside = 1; seen = 1; block(); next
            }
            $0 == ENVIRON["MARKUS_END"] { if (!inside) exit 2; inside = 0; next }
            !inside && !($0 in legacy) { print }
            END { if (inside) exit 2; if (!seen) block() }
        ' "$destination" > "$temp"
    else
        printf '%s\n%s\n%s\n' "$begin" "$content" "$end" > "$temp"
    fi
    if [[ -f "$destination" ]]; then
        cmp -s -- "$destination" "$temp" && { log 'Already configured.'; return 0; }
        local backup
        backup=$(mktemp "${destination}.backup.XXXXXXXX")
        cp -p -- "$destination" "$backup"
        chmod --reference="$destination" "$temp"
        log "Backup: $backup"
    fi
    mv -- "$temp" "$destination"
}

ensure_plug() {
    local destination=$1
    [[ -s "$destination" ]] && return 0
    (( CONFIG_INSTALL )) || skip "vim-plug is missing; use --install to download it."
    require curl
    download https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim "$destination"
}
