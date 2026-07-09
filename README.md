# Claude Dual — run two Claude Desktop instances on Windows

A tiny PowerShell launcher that opens **two fully independent Claude Desktop
windows** side by side — separate sessions, separate local state.

Built and battle-tested by [WiredAndWrenched](https://github.com/WiredAndWrenched).

**Download:** [latest release](https://github.com/WiredAndWrenched/claude-dual/releases/latest)

![Two Claude Desktop windows side by side](docs/screenshot.png)

## Requirements

- **Windows** (uses Task Scheduler / Start Menu shortcut conventions).
- Claude Desktop installed via the **Appx / Microsoft Store style** package.
  Other install methods are untested.
- Run with **Windows PowerShell** (`powershell.exe`, ships with Windows) — not
  PowerShell 7 (`pwsh`), where `Get-AppxPackage` may fail. The `.bat` and the
  hotkey already use `powershell.exe`, so this only matters if you run the
  script manually.

## Why

Claude Desktop is single-instance by default. If you want one window running
an MCP-heavy workflow and a second clean window for chat, you're stuck —
unless you give the second instance its own data directory.

## How it works

1. Resolves `claude.exe` dynamically from the installed Appx package, so the
   launcher **survives Claude version updates** (no hardcoded versioned paths).
2. Launches instance 1 normally and waits until its window actually appears.
3. Launches instance 2 with `--user-data-dir` pointed at a separate profile
   folder.
4. Logs every run to `launch.log` next to the script.

## Install

1. Clone or download this repo anywhere (e.g. `C:\tools\claude-dual`).
2. Run once to test:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\launch-claude-dual.ps1
   ```

   **What you should see:** two Claude windows open. The second window starts
   from a fresh profile, so it will ask you to sign in and set up MCP servers
   separately (see the sign-in note below). The console prints
   `Launched both Claude instances successfully.` when it worked.

3. Optional — custom second-profile location, and/or a longer wait for
   instance 1's window before instance 2 launches (default 15 seconds):

   ```powershell
   .\launch-claude-dual.ps1 -Instance2Dir 'D:\profiles\claude2' -WaitSeconds 30
   ```

### Signing in to instance 2 — read this first

Instance 2 runs on its own profile, so you have to sign in to it separately.
**Use manual email + password.** Do **not** use "Sign in with Google" for the
second instance — the Google OAuth flow does not complete correctly in the
cloned profile. Manual email/password sign-in works reliably. This is the most
common reason people think dual launch is broken when it isn't.

### Hotkey (Ctrl+Alt+C)

Create a shortcut to `Claude Dual.bat` **in your Start Menu or on your
Desktop** (Windows only registers shortcut hotkeys from those locations),
open its Properties, and set the Shortcut key to `Ctrl+Alt+C`.

> **Keep the files together.** `Claude Dual.bat` calls the `.ps1` from its own
> folder (`%~dp0launch-claude-dual.ps1`). Point the shortcut at the `.bat`
> **where it lives in the repo folder** — don't copy the `.bat` off on its own,
> or it won't find the script. The shortcut can live anywhere; the `.bat` and
> `.ps1` must stay side by side.

### Launch at logon

Task Scheduler → Create Task → trigger *At log on* → action:

```
powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\path\to\launch-claude-dual.ps1"
```

## Caveats — read this

- `--user-data-dir` is **inherited Electron/Chromium behavior, not a
  documented Claude Desktop feature**. Any Claude update could change or
  remove it. If dual launch breaks after an update, check `launch.log` first.
- Instance 2 starts with a fresh profile — you sign in and configure MCP
  servers for it separately.
- Windows + Appx (Microsoft Store style) installs only. Not tested against
  other install methods.
- `launch.log` grows over time (the transcript appends on every run) and is
  safe to delete anytime.

## License

MIT — see [LICENSE](LICENSE).

*Not affiliated with or endorsed by Anthropic.*
