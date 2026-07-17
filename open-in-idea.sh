#!/usr/bin/env bash
# Handler for the editorurl:// scheme, registered as a URL handler via
# ~/.local/share/applications/jetbrains-editor-link.desktop.
# Expected input (as delivered by the browser via %u):
#   editorurl://open?/absolute/path/to/file.ext:LINE:COLUMN
#
# Forwards to the JetBrains Toolbox CLI launcher, which finds the right
# running IDE instance/project and opens the file at that position.

set -euo pipefail

LOG_FILE="$(dirname "$0")/handler.log"
IDEA_CLI="$HOME/.local/share/JetBrains/Toolbox/scripts/idea"

uri="${1:-}"
echo "$(date -Iseconds) received: $uri" >>"$LOG_FILE"

payload="${uri#editorurl://open?}"
decoded="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))' "$payload")"

column="${decoded##*:}"
rest="${decoded%:*}"
line="${rest##*:}"
path="${rest%:*}"

# Walk up from the file to find the enclosing IntelliJ project (a directory
# containing .idea), so the file opens inside the already-running window for
# that project instead of as a detached temp-project window. Confirmed by
# testing: only "idea <project-dir> --line <n> <file>" (in that order)
# reuses the existing window; "idea <project-dir> <file>:<line>" falls back
# to a temp project, and "idea <file>:<line>" alone does too.
project_dir="$(dirname "$path")"
while [ "$project_dir" != "/" ] && [ ! -d "$project_dir/.idea" ]; do
  project_dir="$(dirname "$project_dir")"
done

echo "$(date -Iseconds) parsed path=$path line=$line column=$column project_dir=$project_dir" >>"$LOG_FILE"

if [ -d "$project_dir/.idea" ]; then
  exec "$IDEA_CLI" "$project_dir" --line "$line" "$path" >>"$LOG_FILE" 2>&1
else
  exec "$IDEA_CLI" "$path:$line" >>"$LOG_FILE" 2>&1
fi
