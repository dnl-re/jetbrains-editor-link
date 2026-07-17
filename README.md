# jetbrains-editor-link

> [!WARNING]
> This was built for **my own machine** (one specific Linux setup, one
> specific IntelliJ IDEA install via JetBrains Toolbox, one specific home
> directory layout) and is published as-is for reference. It is **not**
> tested or generalized for other systems — paths are hardcoded, the exact
> CLI argument order was reverse-engineered against one IDE build, and it
> assumes tools (`xdg-mime`, JetBrains Toolbox, `python3`) that may not
> exist on yours. Don't expect it to work by just cloning and running it.
> See the "Adapt this to your system" section below for how to actually
> get it working elsewhere.

Lets "Open in Editor" in the React DevTools browser extension jump straight
to the right file/line in a running JetBrains IDE (tested with IntelliJ IDEA
2026.2 via JetBrains Toolbox, on Linux).

## Adapt this to your system

The mechanics here (custom URL scheme → desktop-file handler → IDE CLI)
are portable in principle, but the exact paths and CLI invocation are
specific to how this was built and verified on one machine. Rather than
follow the steps below by hand, the fastest path is to hand this repo to
an agentic coding tool and let it work out your system's specifics (IDE
CLI location, correct argument order for reusing an existing window,
desktop-environment quirks) the same way it was originally derived here —
through trial and error with you confirming what actually happened in the
IDE.

Prompt to run in Claude Code or Codex, from inside a clone of this repo:

```
Adapt this jetbrains-editor-link setup to my system. Read open-in-idea.sh,
jetbrains-editor-link.desktop, and README.md to understand the approach:
a custom editorurl:// URL scheme, handled by a desktop-file-registered
script, that calls the JetBrains IDE CLI to open a file/line inside an
already-running project window.

On my machine:
1. Find my JetBrains IDE CLI launcher (Toolbox script, jetbrains-toolbox
   generated launcher, or a manually created command-line launcher —
   check what actually exists before assuming a path).
2. Figure out the exact CLI argument order that reuses my already-open
   project window instead of opening a detached/temp project. Don't trust
   --help text alone — test candidate invocations and ask me to confirm
   what actually happened in the IDE after each one, the same iterative
   way this was originally figured out.
3. Update open-in-idea.sh (paths, CLI invocation) and
   jetbrains-editor-link.desktop (Exec= path) to match.
4. Register it (xdg-mime on Linux; figure out the macOS/Windows
   equivalent if that's my platform) and verify with a smoke test.
5. Walk me through configuring React DevTools' "Open in Editor URL" to
   point at editorurl://open?{path}:{line}:{column}, and Chrome's
   DevTools → Preferences → Extension → Link handling.

Confirm each step works before moving to the next rather than assuming.
```

Registers a custom `editorurl://` URL scheme that the browser hands off to
`open-in-idea.sh`, which parses the file/line/column and calls the IDE CLI
with the argument order that actually reuses the already-open project
window (`idea <project-dir> --line <n> <file>` — any other order opens a
detached temp-project window instead).

## Files

- `open-in-idea.sh` — the handler script.
- `jetbrains-editor-link.desktop` — registers the script as the OS handler
  for `x-scheme-handler/editorurl`.
- `handler.log` — created at runtime next to the script for debugging; safe
  to delete.

## Prerequisites

- Linux with a freedesktop-compliant desktop environment (`xdg-mime`,
  `xdg-open`, `update-desktop-database`) — GNOME/KDE/etc.
- JetBrains Toolbox installed, with the target IDE launched at least once
  through it (so `~/.local/share/JetBrains/Toolbox/scripts/idea` exists).
- `python3` on PATH (used for URL-decoding).
- The project you want to jump into must have a `.idea` folder — the
  script walks up from the clicked file to find it.

## Setup on a new machine

1. Copy this folder wherever you like, e.g. `~/jetbrains-editor-link/`.
2. Make the script executable:
   ```
   chmod +x open-in-idea.sh
   ```
3. Edit `jetbrains-editor-link.desktop` — the `Exec=` line has an absolute
   path to `open-in-idea.sh`. Update it to match wherever you put the
   folder in step 1.
4. Register the handler:
   ```
   cp jetbrains-editor-link.desktop ~/.local/share/applications/
   update-desktop-database ~/.local/share/applications
   xdg-mime default jetbrains-editor-link.desktop x-scheme-handler/editorurl
   ```
5. Verify registration:
   ```
   xdg-mime query default x-scheme-handler/editorurl
   # should print: jetbrains-editor-link.desktop
   ```
6. Smoke-test without the browser:
   ```
   xdg-open 'editorurl://open?/absolute/path/to/some/file.ts:10:1'
   ```
   The IDE should jump to that file/line in the project window (if one is
   already open for that project) or open it as a temp project (if not).
   Check `handler.log` next to the script if nothing happens.

## Configure React DevTools

React DevTools extension → gear icon → General → "Open in Editor URL" →
Custom:

```
editorurl://open?{path}:{line}:{column}
```

Also, in the browser's own DevTools settings (not the React DevTools
panel) → Preferences → Extension → Link handling → select
"React Developer Tools". Chrome ignores "view source" clicks from React
DevTools otherwise.

The browser will ask once whether to allow opening `editorurl://` links
with this handler — allow and remember it.

## Known limitations

- Hardcoded to the JetBrains Toolbox CLI path; if the IDE isn't managed
  via Toolbox, adjust `IDEA_CLI` in `open-in-idea.sh`.
- Only reuses the existing IDE window if a project window for that file's
  `.idea` root is already open; otherwise the IDE opens it as a
  detached/temp project.
