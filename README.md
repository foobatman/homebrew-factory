# Mindstack factory

Give Claude Code tasks, and have them done on your team's own Macs, each task in a
throwaway virtual machine. There are two parts:

- **The runner** does the work. Everybody whose Mac does tasks has one.
- **The control plane** keeps the tasks and hands them to the runners. A team has one, and
  one person, the operator, runs it.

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

**3. You are done,** and can close the window.

- If it says that the code was already used, and you did not use it, tell your operator at once.
- If this Mac replaces another one of yours, it shows a command with a fingerprint at the end. Read
  it to your operator in person or on a call, not in a chat: somebody who got into your chat could
  send their own instead, and get your tasks.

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

## Part 2: run the control plane

For the operator.

### Install it

On an Apple silicon Mac, or on Linux, with [Homebrew](https://brew.sh):

```sh
brew tap foobatman/factory
brew trust foobatman/factory
brew install postgresql@16 foobatman/factory/factory-control-plane
brew services start postgresql@16
"$(brew --prefix postgresql@16)/bin/createdb" factory_control
factory control-plane serve          # leave it open
```

To keep it on in the background, from login, run `brew services start factory-control-plane`
instead of the last line. That uses the default settings. Its log is
`$(brew --prefix)/var/log/factory-control-plane.log`.

<details>
<summary>On a Linux server without Homebrew</summary>

You need Postgres 16 with a database named `factory_control`, or `DATABASE_URL` set to
another one. For Intel; on ARM, use `arch=arm64`:

```sh
arch=amd64
base=https://github.com/foobatman/mindstack-factory-control-plane/releases/latest/download
curl -fsSLO $base/factory-control-plane-linux-$arch.tar.gz -O $base/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
tar -xzf factory-control-plane-linux-$arch.tar.gz factory-control-plane
sudo install factory-control-plane /usr/local/bin/
factory-control-plane serve
```

Below, write `factory-control-plane` instead of `factory control-plane`.

</details>

**Keep a copy of `~/.mindstack-factory-control-plane/signing-key.pem`** in a safe place. The
control plane does not start without it, and whoever has it can give work to every runner.

**For runners on other computers** it needs an HTTPS address: put a TLS proxy in front, and
start it with `serve -url https://factory.example.com`. Without that, only a runner on the
same computer can connect.
[Settings](https://github.com/foobatman/mindstack-factory-control-plane#settings)

### Add people

In another window, for each person:

```sh
factory control-plane user add dana
factory control-plane enroll-code dana       # prints their install command
factory control-plane runner list            # "connected"
```

Send the command privately: whoever uses it first gets that person's tasks. A Mac that replaces
another one waits until you run `factory control-plane runner approve` with the fingerprint that its
owner reads out to you.

[Every step, and what to do if somebody else used the code](https://github.com/foobatman/mindstack-factory-control-plane/blob/main/docs/enrolling.md)

### Give it work

```sh
factory control-plane task start -user dana <owner/repo> "Fix the date bug"
factory control-plane task watch <the id it printed>
```

The first task for a repository waits until its owner allows it: `task watch` shows the
command. [All commands](https://github.com/foobatman/mindstack-factory-control-plane#use-it)

### Upgrade it

Stop it and copy the database first. A newer version changes the database, and an older one
cannot use it afterwards.

```sh
brew services stop factory-control-plane     # or Ctrl-C where it runs
"$(brew --prefix postgresql@16)/bin/pg_dump" factory_control > ~/factory_control-$(date +%Y%m%d-%H%M%S).sql
brew update && brew upgrade factory-control-plane
brew services start factory-control-plane    # or factory control-plane serve
```

The copy holds the tasks' prompts and results, so keep it private.

### Remove it

```sh
brew services stop factory-control-plane
brew uninstall factory-control-plane
```

The tasks stay in the database, and the signing key in `~/.mindstack-factory-control-plane`.

## Work on it

To build a part from source, see the README of
[the runner](https://github.com/foobatman/mindstack-factory-runner#readme) or of
[the control plane](https://github.com/foobatman/mindstack-factory-control-plane#readme).

## What is here

| File | What it is |
| --- | --- |
| `factory` | The command. `factory runner ...` runs `factory-runner ...`, the way git runs its subcommands |
| `install.sh` | Installs and updates the runner |
| `Formula/` | The Homebrew packages: `factory`, and `factory-control-plane`, which the control plane's release writes |

Each part has its own version: `factory version`, `factory runner version`,
`factory control-plane version`.
