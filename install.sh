#!/bin/bash
# Installs the email-watch skill for Claude Code and checks the Gmail sign-in.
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

if [ -s "$STATE/token.json" ]; then
  echo "Gmail sign-in already done ($STATE/token.json)."
elif [ -s "$STATE/client_secret.json" ]; then
  echo "Found $STATE/client_secret.json. To sign in, run this in a terminal (it opens a browser):"
  echo "  python3 $DEST/watch_email.py auth"
else
  echo "Next: create a Google OAuth 'Desktop app' client, save its JSON as $STATE/client_secret.json,"
  echo "then run:  python3 $DEST/watch_email.py auth"
  echo "Step-by-step: https://github.com/chmod-777-shauli/claude-email-watch#2-connect-gmail-one-time-about-5-minutes"
fi
echo "Start a new Claude Code session to pick up the skill."
