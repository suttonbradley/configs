# About
These are my configurations for terminals/shells and other dev environment things. They're pretty customized and include a lot of aliasing (git especially), custom commands, and prompt customization. Rip whatever you want at your own risk.

# Basic Installs
- [VS build tools](https://visualstudio.microsoft.com/downloads/)
- [CaskaydiaCove nerd font](https://www.nerdfonts.com/font-downloads)
- [PowerToys](https://aka.ms/installpowertoys)
- Powershell 7 (`winget install Microsoft.Powershell`)

## oh-my-posh

### Windows
```powershell
winget install JanDeDobbeleer.OhMyPosh
```

In Powershell: `Install-Module posh-git`

### Linux/WSL
```bash
curl -s https://ohmyposh.dev/install.sh | bash -s
```

### Nushell Setup (All Platforms)
1. Generate oh-my-posh script:
   ```bash
   oh-my-posh init nu --config ~/code/configs/sutton.omp.json > ~/.oh-my-posh.nu
   ```
2. Install and generate zoxide script:
   ```bash
   # Install zoxide
   curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
   # Generate config
   zoxide init nushell > ~/.zoxide.nu
   ```
3. Link nushell config (see [Nushell Config Setup](#nushell-config-setup) below)

Note: `source`ing of these files is done in `env.nu`

## Rust and Rust-based utils
- Install Rust toolchain (don't forget to install [VS Build Tools](https://visualstudio.microsoft.com/))
    ```powershell
    Invoke-WebRequest -Uri https://static.rust-lang.org/rustup/dist/x86_64-pc-windows-msvc/rustup-init.exe -OutFile $env:USERPROFILE\rustup-init.exe
    . $env:USERPROFILE\rustup-init.exe
    ```
    Linux/WSL: `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`
- Cargo-installable utils
    ```
    cargo install cargo-binstall
    cargo binstall erdtree
    cargo binstall git-delta
    cargo binstall ripgrep
    cargo binstall fd-find
    cargo binstall sccache
    cargo binstall cork
    cargo binstall tokei
    cargo binstall eza
    cargo binstall --locked zoxide
    cargo binstall --locked bat
    ```

## Zsh Setup (Linux/WSL)
1. Install [oh-my-zsh](https://ohmyz.sh/):
   ```bash
   sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
   ```
2. Install [fzf](https://github.com/junegunn/fzf#installation) (used by zoxide and the oh-my-zsh fzf plugin)
3. Install [fzf-tab](https://github.com/Aloxaf/fzf-tab) into oh-my-zsh custom plugins:
   ```bash
   git clone https://github.com/Aloxaf/fzf-tab ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/fzf-tab
   ```
4. Install `eza`, `zoxide` and `oh-my-posh` (see above); `zshrc` calls all three. It also sets `RUSTC_WRAPPER=sccache`, so cargo builds fail until `sccache` is installed.
5. Symlink zshrc, make zsh the login shell, and put `~/.local/bin` on PATH (zsh doesn't read `~/.profile`):
   ```bash
   ln -sf ~/code/configs/zsh/zshrc ~/.zshrc
   chsh -s /usr/bin/zsh
   echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zprofile
   ```

## Git Config
- **Set up git** config (including git-delta and vscode) by pasting [gitconfig](./gitconfig) into global git config (`git config --global --edit`)

## Nushell Config Setup
Link the nushell config files from this repo to the expected nushell config location:

### Linux/WSL
```bash
mkdir -p ~/.config/nushell
ln -sf ~/code/configs/nu/env.nu ~/.config/nushell/env.nu
ln -sf ~/code/configs/nu/config.nu ~/.config/nushell/config.nu
```

### Windows
```powershell
New-Item -ItemType SymbolicLink -Path (Join-Path $env:APPDATA "nushell\env.nu") -Value (Join-Path $env:USERPROFILE "code\configs\nu\env.nu") -Force
New-Item -ItemType SymbolicLink -Path (Join-Path $env:APPDATA "nushell\config.nu") -Value (Join-Path $env:USERPROFILE "code\configs\nu\config.nu") -Force
```

## erdtree config
Create a symbolic link from the location erdtree expects to the `.erdtree.toml` here:
### Windows
```powershell
if(Test-Path $env:APPDATA\erdtree) {
    Remove-Item -Recurse $env:APPDATA\erdtree
}
New-Item -ItemType Directory $env:APPDATA\erdtree
New-Item -ItemType SymbolicLink -Path $env:APPDATA\erdtree\.erdtree.toml -Value (Join-Path $env:USERPROFILE "code\configs\.erdtree.toml")
```
### Linux/WSL
```bash
mkdir -p ~/.config/erdtree
ln -sf ~/code/configs/.erdtree.toml ~/.config/erdtree/.erdtree.toml
```


## herdr config
[herdr](https://herdr.dev) keeps everything in one file. The rest of
`~/.config/herdr/` is runtime state (sockets, logs, `session.json`), so only
`config.toml` gets linked:
### Linux/WSL
```bash
mkdir -p ~/.config/herdr
ln -sf ~/code/configs/herdr.toml ~/.config/herdr/config.toml
```
### Windows
```powershell
New-Item -ItemType SymbolicLink -Path (Join-Path $env:APPDATA "herdr\config.toml") -Value (Join-Path $env:USERPROFILE "code\configs\herdr.toml") -Force
```
After editing: `herdr config check` to validate, `herdr server reload-config` to apply.

## Herdr app (Windows) + herdr-core in WSL
The Herdr desktop app runs on Windows; its terminals run in herdr-core (`hc`)
inside WSL. Separate from the TUI's `herdr.toml` above. The app's own settings
(`keys.json`, `settings.json`) live in `%USERPROFILE%\.config\herdr-app`.

Lost terminals (WSL shutdown, core crash) come back as fresh shells in their
last folder, with the same `$HC_TERMINAL_ID`, but their program is never rerun.
hc's native resume (OSC 7577) is disabled for a root core, and Claude Code
doesn't emit it anyway. So `claude/hc-resume.sh` (a Claude Code hook) records
each terminal's Claude session, and `zsh/herdr.zsh` runs `claude --resume <id>`
at the recovered shell's first prompt.

New machine:
1. WSL basics (then `wsl --shutdown` from PowerShell to apply):
   ```bash
   printf '[boot]\nsystemd=true\n' | sudo tee -a /etc/wsl.conf   # hc runs under systemd --user, outlives logins
   chsh -s /usr/bin/zsh                               # recovered terminals get the login shell
   sudo apt install jq                                # used by the hook
   ```
   hc copies its environment from the login shell, so `~/.zprofile` needs the PATH
   bits `.zshrc` doesn't add (`claude` lives in `~/.local/bin`):
   ```bash
   export PATH="$HOME/.local/bin:$PATH"
   . "$HOME/.cargo/env"
   ```
2. Install the [Herdr app](https://herdr.dev) on Windows. Settings → Machines →
   pick the distro, Restart; Setup installs `hc` in it. In the app's `settings.json`
   add `"worktrees": { "directory": "~/code/git-worktrees" }` (matches `worktree.zsh`).
3. Link the configs (zsh side is already in `zshrc`):
   ```bash
   # restore_screen: show a lost terminal's last screen above its new shell
   mkdir -p ~/.config/herdr-core
   ln -sf ~/code/configs/herdr-core.toml ~/.config/herdr-core/config.toml
   # skill: Claude uses hc / herdr-app ("open a split pane to build this")
   ln -sfn ~/code/configs/claude/skills/herdr-core ~/.claude/skills/herdr-core
   # the skill calls `herdr-app`; WSL only finds the Windows exe as `herdr-app.exe`
   ln -sf "$(command -v herdr-app.exe)" ~/.local/bin/herdr-app
   ```
4. Register the hook in `~/.claude/settings.json` (merge into existing `hooks`;
   adjust the path if `$HOME` isn't `/root`):
   ```json
   "hooks": {
     "SessionStart": [{ "hooks": [{ "type": "command", "command": "/root/code/configs/claude/hc-resume.sh" }] }],
     "SessionEnd":   [{ "hooks": [{ "type": "command", "command": "/root/code/configs/claude/hc-resume.sh" }] }]
   }
   ```
5. Check: start `claude` in a Herdr pane, `wsl --shutdown`, reopen Herdr; it should resume.

### Ctrl+P shows agents' live titles (`picker-live`)
Shipped `picker` labels unnamed tabs "1", "2"; `herdr-app/mods/picker-live/main.js` is
a clone that shows/searches the same label as the tab bar (agent's live title). Shipped
mods get restored on start, hence the clone. Install (WSL):
```bash
H=$(wslpath "$(powershell.exe -NoProfile -c '$env:USERPROFILE' | tr -d '\r')")/.config/herdr-app
herdr-app do mod.clone '{"name":"picker","as":"picker-live"}'
cp ~/code/configs/herdr-app/mods/picker-live/main.js $H/mods/picker-live/
herdr-app check "$(wslpath -w $H/mods/picker-live)"
sed -i 's|"ctrl-p": "mod.open:picker"|"ctrl-p": "mod.open:picker-live"|' $H/keys.json   # then: no $H/keys.error
```
Also add a line to `$H/AGENTS.local.md` saying so. Undo: point `ctrl-p` back to
`mod.open:picker`; delete `$H/mods/picker-live`. After a Herdr update changes `picker`,
re-clone and re-apply (the diff is small: `clean()`/`label()` from `sheet-tabs`, used in `rows()`).

## Claude Code output style
`claude/output-styles/terse.md` keeps answers short (system-prompt level, stronger than CLAUDE.md):
```bash
mkdir -p ~/.claude/output-styles
ln -sf ~/code/configs/claude/output-styles/terse.md ~/.claude/output-styles/terse.md
```
Then set `"outputStyle": "terse"` in `~/.claude/settings.json` (or `/config` → Output style). Applies to new sessions.


## espanso
[Install espanso](https://espanso.org/install/), then:

### Windows
For home:
```powershell
cp -Force $home/code/configs/espanso/config/default.yml $env:appdata/espanso/config/
"imports:`n  - `"$($home -replace '\\', '\\')\\code\\configs\\espanso\\match\\base.yml`"" | Out-File -Force $env:appdata/espanso/match/base.yml
```
(Note the replace looks like it does nothing here but the first one you're escaping the regex sequence so it's really replacing '\' with '\\')

For work:
```powershell
cp -Force $home/code/configs/espanso/config/default.yml $env:appdata/espanso/config/
"imports:`n  - `"$($home -replace '\\', '\\')\\code\\configs\\espanso\\match\\base.yml`"`n  - `"$($home -replace '\\', '\\')\\<path-from-home-to>\\espanso.yaml`"" | Out-File -Force $env:appdata/espanso/match/base.yml
```

### Mac
To set up espanso in nushell, do:
```nushell
cp -f $"($env.home)/code/configs/espanso/config/default.yml" $"($env.home)/Library/Application Support/espanso/config"
echo $"imports:\n  - \"($env.home)/code/configs/espanso/match/base.yml\"\n  - \"($env.home)/espanso.yml\"\n" | save -f $"($env.home)/Library/Application Support/espanso/match/base.yml"
```

## Karabiner-Elements (Mac)
Windows-style shortcuts (Ctrl+letter → Cmd+letter, Home/End, etc.), skipped in terminal apps. Link the whole directory, not just `karabiner.json`, so Karabiner keeps auto-reloading on change:
```bash
mv ~/.config/karabiner ~/.config/karabiner.bak  # if it exists
ln -s ~/code/configs/karabiner ~/.config/karabiner
```
Adding a new terminal app? Append its bundle id to every `frontmost_application_unless` list in both `karabiner.json` and `assets/complex_modifications/windows-editing.json`, or Ctrl+C there becomes Cmd+C.

## [Windows] Disabling web search on start menu
Write a reg key `BingSearchEnabled` (DWord w/ value 0) under `Computer\HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Search`:

```powershell
Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" -Name "BingSearchEnabled" -Value 0 -Type DWord
```

# nvim
## Get nvim
Needs Neovim 0.12+ (nvim-treesitter), plus the `tree-sitter` CLI and a C compiler to build parsers.
```powershell
winget install Neovim.Neovim
```
Linux: distro packages are often too old (Ubuntu's apt has 0.11); use the [release tarball](https://github.com/neovim/neovim/releases/latest):
```bash
mkdir -p ~/.local/opt && curl -sSfL https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$(uname -m).tar.gz | tar xz -C ~/.local/opt
ln -sf ~/.local/opt/nvim-linux-$(uname -m)/bin/nvim ~/.local/bin/nvim
```

## symlink nvim config to this repo
(Windows)
```powershell
New-Item -ItemType SymbolicLink -Path (Join-Path $env:LOCALAPPDATA "nvim") -Value (Join-Path $env:USERPROFILE "code\configs\nvim")
```
(MacOS/Linux)
```bash
rm -rf ~/.config/nvim
ln -s ~/code/configs/nvim ~/.config/nvim
```

## Manual VIM setup:
- rustaceanvim plugin:
    - Install codelldb (not auto-installable by `Mason`): `:MasonInstall codelldb`
    - Add rust-analyzer (`Mason` doesn't install at expected path): `rustup component add rust-analyzer`

## Get LLVM
From [Github releases](https://github.com/llvm/llvm-project/releases) (winget doesn't add to path)
