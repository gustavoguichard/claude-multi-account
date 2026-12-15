# multi-account

Ever dreamed of keeping your client's Claude account and your own on the same Mac, without logging out and back in every time you switch projects? 🤯

Then just drop in **multi-account**! 🚀

It asks a few questions, and that's it:

- **Claude Code picks the account by folder:** the client's folders use the client's account, and everywhere else uses yours.
- **One desktop launcher per account,** each with its own login and its own icon color 🎨
- **Two, three, four accounts or more,** with the same settings, skills and plugins on all of them.

No more `/logout`. No more "oops, that one went on my own bill". 😅

![Icon colors for extra accounts](skills/multi-account/assets/icon-colors.png)

## Install

As a plugin:

```text
/plugin marketplace add gustavoguichard/claude-multi-account
/plugin install multi-account@multi-account
```

Or by hand:

```sh
git clone https://github.com/gustavoguichard/claude-multi-account.git
cp -R claude-multi-account/skills/multi-account ~/.claude/skills/
```

Then open Claude Code and say: *"I want to use two Claude accounts."*

## Requirements

- macOS with zsh (the default shell), bash or fish
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- [Claude desktop](https://claude.ai/download) in `/Applications`, only for the desktop launchers
- Xcode Command Line Tools (`xcode-select --install`), only for the colored icons

## How it works

**Claude Code.** Claude Code reads its login and settings from `CLAUDE_CONFIG_DIR`, which defaults to `~/.claude`. Each extra account gets its own folder, `~/.claude-<slug>`. A shell hook (zsh, bash or fish) points `CLAUDE_CONFIG_DIR` at that folder whenever you `cd` into one of the account's project folders, and unsets it when you leave. Claude Code then keeps a separate `.claude.json` and Keychain item per account. `settings.json`, `CLAUDE.md`, skills, plugins, commands, agents and hooks are symlinked from `~/.claude`, so every account shares them.

**Claude desktop.** Each account gets a small launcher app that opens the regular `/Applications/Claude.app` with its own data folder (`--user-data-dir`), so each instance keeps its own login. If that account's instance is already open, the launcher brings it to the front instead of opening a second copy. Claude.app itself is never modified, so auto-update keeps working.

## What it touches

| Path | What |
|---|---|
| `~/.claude-<slug>/` | Config folder of each extra account |
| `~/.config/claude-multi-account/folders.tsv` | Map of project folders to accounts |
| `~/.zshrc`, `~/.bashrc` or `~/.config/fish/conf.d/claude-multi-account.fish` | One marked hook block (an existing file is backed up first) |
| `~/Applications/Claude.app` | Launcher for the default account |
| `/Applications/Claude <Label>.app` | Launcher for each extra account |
| `~/Library/Application Support/Claude-<slug>/` | Desktop data of each extra account |

## Limits

- The CLI switches only for sessions started from a zsh, bash or fish shell inside a mapped folder. IDE extensions, and the desktop app opened without a launcher, use the default account.
- While running, every desktop instance shows Claude's own icon and name in the Dock and in ⌘Tab. The colored icon shows in Finder, Spotlight and Launchpad.
- The first desktop login of an extra account must happen with no other Claude instance open: the browser sends the sign-in back through a `claude://` link, and macOS hands that link to the instance that started first.

Removing everything is covered at the end of [SKILL.md](skills/multi-account/SKILL.md#undo).

## License

[MIT](LICENSE)
