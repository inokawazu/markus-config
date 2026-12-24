source "${0:A:h:h}/common.zsh"
require julia
if (( CONFIG_INSTALL )); then
    log 'Install Julia packages: OhMyREPL, Revise, CodeTracking, PkgTemplates, LanguageServer'
    if (( ! CONFIG_DRY_RUN )); then
        julia --startup-file=no -e 'import Pkg; Pkg.add(["OhMyREPL", "Revise", "CodeTracking", "PkgTemplates"])'
        julia --startup-file=no --project="$HOME/.julia/environments/nvim-lspconfig" \
            -e 'import Pkg; Pkg.add("LanguageServer")'
    fi
else
    julia --startup-file=no -e 'exit(Base.find_package("Revise") !== nothing ? 0 : 1)' \
        || skip 'Julia startup packages are missing; use --install.'
fi
escaped=${CONFIG_ROOT//\\/\\\\}
escaped=${escaped//\"/\\\"}
escaped=${escaped//\$/\\\$}
managed_block "$HOME/.julia/config/startup.jl" '#' julia "include(\"$escaped/startup.jl\")"
