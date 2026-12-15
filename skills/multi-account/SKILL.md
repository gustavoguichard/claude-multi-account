---
name: multi-account
description: Set up two or more Claude accounts on one Mac, each logged in separately. Claude Code picks the account by folder (a client's folder uses the client's paid account, everything else uses your own), and each account gets its own Claude desktop launcher with its own login and icon color. Interviews the person first, then creates the config folders, the shell hook (zsh, bash or fish) and the launchers, and verifies the logins stay apart. Use when someone wants different Claude accounts per folder, per client or per company, a second Claude login, a separate Claude desktop app for another account, or says "conta do cliente", "duas contas do Claude", "login diferente por pasta", "multiple Claude accounts", "switch Claude account per project".
---

# Claude multi-account

Give each Claude account its own login on one Mac:

- **Claude Code (CLI):** each account has its own config folder (`~/.claude-<slug>`). A shell hook (zsh, bash or fish) sets `CLAUDE_CONFIG_DIR` to it inside that account's folders and unsets it outside. Claude Code then keeps a separate login per folder: its own `.claude.json` and its own Keychain item (`Claude Code-credentials-<hash>`). Settings, `CLAUDE.md`, skills, plugins, commands, agents and hooks are symlinked from `~/.claude`, so they stay shared.
- **Claude desktop:** each account gets an AppleScript launcher that opens the unchanged `/Applications/Claude.app` with its own data folder (`--user-data-dir`). The launcher only brings the window forward when that instance is already open. Extra accounts get a hue-shifted Claude icon on the launcher.

Speak the person's language throughout. Announce each change and wait for a yes before touching their files.

## Scripts

All scripts are in `scripts/` next to this file. Run them with `bash`.

| Script | Does |
|---|---|
| `status.sh` | Shows config folders with their logged-in email, Keychain credential items, the folder map, the hook and the running desktop instances. Read-only. |
| `setup-account.sh <slug> <folder>...` | Creates `~/.claude-<slug>`, symlinks the shared files from `~/.claude`, copies the existing session history of those folders, and maps each folder to the account in `~/.config/claude-multi-account/folders.tsv`. Safe to rerun. |
| `install-hook.sh [zsh\|bash\|fish] [rc]` | Appends the hook block once, for the shell given or the one in `$SHELL`: to `~/.zshrc`, to `~/.bashrc`, or to `~/.config/fish/conf.d/claude-multi-account.fish`. An existing file is backed up first at `<rc>.bak-claude-multi-account`. The hook reads the folder map, and the deepest matching folder wins. zsh and fish switch on every `cd`; bash switches before every prompt and when `claude` runs. |
| `make-launcher.sh <app> <slug\|default> [hue] [preview.png]` | Builds a launcher app. `default` opens the plain instance. A slug opens `Claude-<slug>` with `CLAUDE_CONFIG_DIR=~/.claude-<slug>`. |

## Workflow

### 1. Preflight

Run `bash scripts/status.sh` and these checks:

- `sw_vers` shows macOS. `echo $SHELL` shows zsh, bash or fish; for any other shell, stop and say this skill supports only those three. If the person uses more than one of them, install the hook for each.
- bash only: macOS terminals start bash as a login shell, which reads `~/.bash_profile` and not `~/.bashrc`. If `~/.bash_profile` does not source `~/.bashrc`, plan to add `[[ -f ~/.bashrc ]] && . ~/.bashrc` to it, and list that in the plan.
- `command -v claude` shows Claude Code is installed.
- `ls -d /Applications/Claude.app` is needed only for desktop launchers.
- `xcrun --find swiftc` is needed only for colored icons. Without it, launchers keep Claude's icon; `xcode-select --install` adds it.
- `grep -rn CLAUDE_CONFIG_DIR ~/.zshrc ~/.zprofile ~/.zshenv ~/.bashrc ~/.bash_profile ~/.profile ~/.config/fish 2>/dev/null` should find nothing outside the `claude-multi-account` block. If another hook or export sets it, show it and ask before going on.

### 2. Interview

Use AskUserQuestion for choices. If it is not available, ask in plain text, one short message per topic. Free text (names, emails, folders) goes through the "Other" option or a plain question.

1. **How many accounts?** Options: 2, 3, 4. "Other" covers more.
2. **For each account,** in one plain message:
   - a short label, such as `Pessoal`, `Acme` or `Cliente X`
   - the account email, used only to check the logins at the end
   - which account is the **default**: the one used everywhere not mapped, kept in `~/.claude`. There is exactly one default.
   - for every other account, the folders where it applies, each with its full path, `~` allowed
3. **Which account is logged in today?** `status.sh` shows the email in `~/.claude.json`. If it is not the chosen default, plan to log the default in again at step 5.
4. **Desktop launchers?** Options: all accounts, none, choose. Without them, the desktop app keeps a single account.
5. **Icon color for each extra account.** Show `assets/icon-colors.png` (read it to display it). Options and hue values: blue `3.4`, green `1.75`, purple `-1.75`, pink `-0.87`, amber `0.45`. The default account keeps Claude's own icon.

Derive each slug from its label: lowercase letters, digits and dashes, for example `cliente-x`.

### 3. Plan and confirm

Show one table with each account: label, slug, config folder, mapped folders, launcher name and icon color. List every file the run touches:

- `~/.claude-<slug>/`
- `~/.config/claude-multi-account/folders.tsv`
- the shell's rc file, after a backup: `~/.zshrc`, `~/.bashrc` (and `~/.bash_profile` if it needs to source it), or `~/.config/fish/conf.d/claude-multi-account.fish`
- `~/Applications/Claude.app` for the default account
- `/Applications/Claude <Label>.app` for the others
- `~/Library/Application Support/Claude-<slug>/`, which the app creates on first run

Wait for a yes.

### 4. Apply

1. For each non-default account, run `bash scripts/setup-account.sh <slug> <folder>...`.
2. Run `bash scripts/install-hook.sh <shell>` for each shell the person uses.
3. Check the hook in a fresh shell for each mapped folder and for one folder outside all of them:
   - zsh: `zsh -ic 'cd "<folder>" && echo "$CLAUDE_CONFIG_DIR"'`
   - bash: `bash -lic 'cd "<folder>" && _claude_accounts_hook && echo "$CLAUDE_CONFIG_DIR"'`
   - fish: `fish -ic 'cd "<folder>"; echo $CLAUDE_CONFIG_DIR'`
   An empty line outside means the default account is used.
4. Launchers, if chosen:
   - default: `bash scripts/make-launcher.sh ~/Applications/Claude.app default`
   - others: `bash scripts/make-launcher.sh "/Applications/Claude <Label>.app" <slug> <hue>`

### 5. Logins (the person does these)

Claude Code, for each non-default account:

1. Open a new terminal tab. Tabs that were already open did not load the hook.
2. `cd` into one of the account's folders and run `claude`.
3. Inside Claude Code, run `/login` with that account.

For the default account, if step 2.3 found the wrong account logged in, do the same outside every mapped folder: run `claude`, then `/logout`, then `/login`.

Claude desktop, first login of each extra launcher:

1. Quit every Claude window with ⌘Q.
2. Open only that account's launcher and sign in.

The browser hands the sign-in back through a `claude://` link. macOS gives that link to whichever Claude instance started first, so another instance left open would receive this account's login. After the login, open the other launchers normally. The login is remembered, so this is needed only once per account.

### 6. Verify

Run `bash scripts/status.sh` and check:

- every config folder shows the expected email;
- there is one `Claude Code-credentials…` Keychain item per logged-in config folder. The default is unsuffixed and each extra one has a `-<hash>` suffix.

Don't report success until both hold.

Then tell the person:

- Remove the real Claude from the Dock and pin `~/Applications/Claude.app` in its place. The real app's Dock icon only focuses whichever instance is already open.
- While running, every instance shows Claude's own icon and name in the Dock and in ⌘Tab. The colored icon appears in Finder, Spotlight and Launchpad. The only fix is a re-signed copy of `Claude.app`, which loses auto-update and can break features that rely on the official signature. Don't build one.

## Limits

- The CLI switches only for sessions started from a zsh, bash or fish shell inside a mapped folder. A session already running, an IDE extension, or Claude desktop opened outside its launcher uses the default account.
- Session history and project memory live in each account's config folder. `setup-account.sh` copies the existing history of mapped folders once; later sessions stay in the account that ran them.
- To give one account different settings, replace its symlink with a real file: `rm ~/.claude-<slug>/settings.json && cp ~/.claude/settings.json ~/.claude-<slug>/`.
- `claude://` links opened from the browser always go to the first desktop instance that started.

## Adding an account or folder later

Rerun `setup-account.sh` with the new slug or extra folders, open a new tab and log in. The hook reads the map on every `cd`, so it needs no change. Build a launcher if wanted.

## Undo

For each extra account (log out first, so its Keychain item goes away):

```sh
CLAUDE_CONFIG_DIR=~/.claude-<slug> claude   # then /logout
rm -rf ~/.claude-<slug> "/Applications/Claude <Label>.app" "$HOME/Library/Application Support/Claude-<slug>"
```

Then remove the shared parts:

```sh
rm -rf ~/.config/claude-multi-account ~/Applications/Claude.app
```

Finally, delete the block from `# >>> claude-multi-account >>>` to `# <<< claude-multi-account <<<` in `~/.zshrc` or `~/.bashrc`, or restore its `.bak-claude-multi-account` backup. For fish, delete `~/.config/fish/conf.d/claude-multi-account.fish`.
