#!/bin/sh
# Keep Zoom's secondary windows (screen-share toolbar, meeting controls,
# participants, chat, settings, the pre-join/login window) floating instead of
# letting AeroSpace tile them mid-call.
#
# Zoom opens several real AXWindows per meeting and AeroSpace 0.21 has no
# is-dialog matcher, so all of them join the tiling tree and the workspace
# resplits every time a toolbar appears. Unlike Edge, Zoom's titles are stable
# and short — so instead of an allowlist of popups (open-ended), this keeps an
# allowlist of the two or three windows worth tiling and floats everything else.
# The rule floats every new window up front and this script tiles back the
# main ones.
#
# ponytail: title allowlist — a Zoom release that renames the main window (it has
# already gone "Zoom" -> "Zoom Cloud Meetings" -> "Zoom Workplace" across
# versions) leaves that window floating; alt-shift-space tiles it back.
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
'Zoom Workplace' | 'Zoom Meeting' | 'Zoom Webinar')
	aerospace layout tiling --window-id "$AEROSPACE_WINDOW_ID"
	;;
esac
