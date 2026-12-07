#!/bin/bash
# Installs the email-watch skill for Claude Code and connects Gmail if it isn't yet.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.claude/skills/email-watch"
STATE="$HOME/.claude/email-watch"

command -v python3 >/dev/null || { echo "python3 is required (macOS: xcode-select --install)"; exit 1; }
if [ "$SRC" != "$(cd "$DEST" 2>/dev/null && pwd || true)" ]; then
  mkdir -p "$DEST"
  cp "$SRC/SKILL.md" "$SRC/watch_email.py" "$DEST/"
fi
mkdir -p "$STATE"; chmod 700 "$STATE"
echo "Skill installed in $DEST"

if [ -s "$STATE/imap.json" ] || [ -s "$STATE/token.json" ]; then
  echo "Gmail is already connected."
elif [ -t 0 ]; then
  echo
  echo "Connect Gmail with an app password (create one at https://myaccount.google.com/apppasswords)."
  read -r -p "Do it now? [Y/n] " yn
  case "${yn:-y}" in [Yy]*) python3 "$DEST/watch_email.py" setup-imap ;; *) echo "Later: python3 $DEST/watch_email.py setup-imap" ;; esac
else
  echo "Gmail is not connected yet. The user should:"
  echo "  1. create an app password at https://myaccount.google.com/apppasswords"
  echo "  2. run in their own terminal:  python3 $DEST/watch_email.py setup-imap"
  echo "(No app passwords on the account? See the Google Cloud option:"
  echo " https://github.com/chmod-777-shauli/claude-email-watch#2-connect-gmail-one-time-about-2-minutes)"
fi
echo "Start a new Claude Code session to pick up the skill."
