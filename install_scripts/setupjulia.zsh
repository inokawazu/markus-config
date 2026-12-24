#!/usr/bin/env zsh
exec zsh "${0:A:h:h}/setup.zsh" --install julia "$@"
