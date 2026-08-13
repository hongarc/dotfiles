#!/bin/sh
# Keep Thunderbird's secondary windows (calendar event, reminder, compose,
# settings, address book) floating instead of letting AeroSpace tile them.
#
# AeroSpace 0.21 can only match app-id and window-title, and a Thunderbird popup
# has an arbitrary title — a calendar event window is titled with the event
# summary — so no title allowlist can recognise one. What is reliable: the mail
# window is the app's first window, so any window that shows up while another
# Thunderbird window already exists is a popup. The rule floats every new window
# up front and this script tiles back the mail window.
#
# ponytail: window count, not popup detection — a second mail window, or
# reopening the mail window while a popup is up, stays floating; alt-shift-space
# tiles it back.
set -eu

APP=${1:-org.mozilla.thunderbirdbeta}

count() {
	aerospace list-windows --all --format '%{app-bundle-id}' | grep -c "^$APP\$"
}

# The new window is already listed, so 1 means it is the only one: the mail window.
if [ "$(count)" -le 1 ]; then
	aerospace layout tiling --window-id "$AEROSPACE_WINDOW_ID"
fi
