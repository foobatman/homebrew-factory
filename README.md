# Mindstack factory

Give Claude Code tasks, and have them done on your team's own Macs, each task in a
throwaway virtual machine. There are two parts:

- **The runner** does the work. Everybody whose Mac does tasks has one.
- **The control plane** keeps the tasks and hands them to the runners. A team has one, and
  one person, the operator, runs it.

> The first releases for the commands below are not out yet.

## Part 1: run the runner

You need a Mac with Apple silicon (M1 or later), 20 GB of free disk space and a Claude
subscription. Linux with KVM works too, on Intel and ARM, but there the runner does not stay
on in the background by itself: leave `factory runner start` open.

**1. Ask your operator for your install command.** It looks like this, and works for 10
minutes:

```sh
curl -fsSL https://raw.githubusercontent.com/foobatman/homebrew-factory/main/install.sh | sh -s -- -url https://factory.example.com -key KEY XXXX-XXXX-XXXX-XXXX
```

**2. Open Terminal, paste it and press Enter.** It asks you to:

- confirm the control plane's address;
- sign in to Claude in your browser, after it has prepared for some minutes;
- say whether the runner may stay on in the background. Press Enter for yes.

**3. Read the last line to your operator,** in person or on a call. It has the fingerprint
of your Mac. Do not send it in a chat. Once they have approved it, you are done, and can
close the window.

If it stops halfway, run the same command again: it goes on where it was.

| To | Run, in a new Terminal window |
| --- | --- |
| See whether it works | `factory runner status` |
| Update it | `factory runner update` |
| Turn it off, or on again | `factory runner background off`, `factory runner background on` |
| Leave the control plane | `factory runner unenroll` |

**Without a control plane,** leave out everything after `install.sh | sh`. Setup then asks
which repositories it may work on, and you give it tasks yourself:

```sh
factory runner task start <owner/repo> "Say what this repository does"
factory runner task watch <the id it printed>
```

**To remove it,** run `factory runner background off`, then
`rm ~/.local/bin/factory ~/.local/bin/factory-runner`. Your sign-in, tasks and the image are
in `~/.mindstack-factory`; delete that folder too if you want them gone.

More: [the runner's README](https://github.com/foobatman/mindstack-factory-runner#readme).

## Part 2: run the control plane

For the operator, on an Apple silicon Mac or on Linux, with [Homebrew](https://brew.sh). For
a Linux server without it, see the
[control plane's README](https://github.com/foobatman/mindstack-factory-control-plane#install-on-a-linux-server).

```sh
brew tap foobatman/factory
brew trust foobatman/factory
brew install postgresql@16 foobatman/factory/factory-control-plane
brew services start postgresql@16
"$(brew --prefix postgresql@16)/bin/createdb" factory_control
factory control-plane serve          # leave it open
```

Then, in another window, for each person:

```sh
factory control-plane user add dana
factory control-plane enroll-code dana       # prints their install command
factory control-plane runner approve <the fingerprint they read out>
```

Give it work:

```sh
factory control-plane task start -user dana <owner/repo> "Fix the date bug"
factory control-plane task watch <the id it printed>
```

Runners on other Macs reach it over HTTPS only. More about that, upgrades and backups:
[the control plane's README](https://github.com/foobatman/mindstack-factory-control-plane#readme).

## What is here

| File | What it is |
| --- | --- |
| `factory` | The command. `factory runner ...` runs `factory-runner ...`, the way git runs its subcommands |
| `install.sh` | Installs and updates the runner |
| `Formula/` | The Homebrew packages: `factory`, and `factory-control-plane`, which the control plane's release writes |

Each part has its own version: `factory version`, `factory runner version`,
`factory control-plane version`.
