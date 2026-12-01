#!/usr/bin/env bash
# Run the tokyo-night-tmux plugin with the current Omarchy theme's colors.
# The plugin builds its whole status bar from one THEME array declared in
# src/themes.sh; swap in the Omarchy palette right after it loads, so the
# plugin's own icons and layout are kept and only the colors change. The
# plugin's files stay untouched, so TPM updates are safe.

PLUGIN="$HOME/.config/tmux/plugins/tokyo-night-tmux/tokyo-night.tmux"
PALETTE="$HOME/.local/state/omarchy/current/theme/tmux-palette.sh"

[[ -f $PLUGIN ]] || exit 0

# The plugin declares its palette at the top level when it sources themes.sh,
# then starts calling tmux. Load the Omarchy colors on that first tmux call,
# before any color is used. (Wrapping `source` instead would make the palette
# local to the wrapper function.)
palette_loaded=0
tmux() {
  if (( ! palette_loaded )); then
    palette_loaded=1
    [[ -f $PALETTE ]] && builtin source "$PALETTE"
  fi
  command tmux "$@"
}

builtin source "$PLUGIN"
