#!/bin/sh
# Keep browser auth popups (Google OAuth, Claude.ai login, ...) floating instead
# of letting AeroSpace tile them.
#
# AeroSpace 0.21 cannot tell a popup from a window: matchers are app-id and
# window-title only, and at [[on-window-detected]] time Edge has not set the
# title yet ("Untitled"), so a title matcher never fires. So the rule floats
# EVERY new Edge window up front and this script tiles it back once the title
# proves it is not an auth popup — that way a popup never joins the tiling tree
# and never splits the workspace.
#
# ponytail: title polling, not popup detection — on timeout we assume "normal
# window" and tile; rescue a slow popup with alt-shift-space.
set -eu

title() {
	aerospace list-windows --all --format '%{window-id}%{tab}%{window-title}' |
		awk -F'\t' -v id="$AEROSPACE_WINDOW_ID" '$1 == id { print $2 }'
}

i=0
while [ $i -lt 30 ]; do
	title=$(title)
	case $title in
	'' | Untitled*) ;;
	*) break ;;
	esac
	sleep 0.1
	i=$((i + 1))
done

case $title in
*[Ss]ign\ [Ii]n*|*[Ss]ign\ [Uu]p*|*[Ll]og\ [Ii]n*|*[Aa]uthoriz*|*[Aa]uthenticat*|*[Oo][Aa]uth*|*[Cc]onsent*) ;;
*) aerospace layout tiling --window-id "$AEROSPACE_WINDOW_ID" ;;
esac
