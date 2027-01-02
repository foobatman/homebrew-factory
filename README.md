# Mindstack factory

Give Claude Code tasks, and have them done on your team's own Macs, each task in a
throwaway virtual machine. There are two parts:

- **The runner** does the work. Everybody whose Mac does tasks has one.
- **The control plane** keeps the tasks and hands them to the runners. A team has one, and
  one person, the operator, runs it.

## Part 1: run the runner

You need a Mac with Apple silicon (M1 or later), 20 GB of free disk space and a Claude
subscription.

**1. Get your address, key and code.** Sign in to your team's web page, where "Connect your Mac"
shows them, or ask your operator. They work for 10 minutes. Don't share the code with anybody. Some
pages give you one install command instead, with the same three in it:

```sh
curl -fsSL https://raw.githubusercontent.com/foobatman/homebrew-factory/main/install.sh | sh -s -- -url https://factory.example.com -key KEY XXXX-XXXX-XXXX-XXXX
```

**2. Install the runner,** with the app or in Terminal. Both do the same.

- **With the app** (macOS 14 or later), if you do not use Terminal:
  1. Download [Factory Runner](https://github.com/foobatman/homebrew-factory/releases/latest/download/factory-runner-darwin-arm64.pkg)
     and open it. Your Mac asks you to allow it the first time: press **Done**, open System
     Settings > Privacy & Security, scroll down and press **Open Anyway**. It asks for your
     Mac's password.
  2. Close the installer. The app opens by itself. Copy the address, the key and the code into
     its three fields, or paste the whole install command into the first one. Check that the
     address is your team's.
  3. Sign in to Claude in your browser, when the app asks for it, and paste the code that you get.
- **In Terminal:** paste the install command and press Enter. It asks you to confirm the address,
  to sign in to Claude in your browser, and whether the runner may stay on in the background. Press
  Enter for yes.

Either way it prepares for some minutes first.

**3. You are done,** and can close the window. The runner stays on, also after a restart.

- If it says that the code was already used, and you did not use it, tell your operator at once.
- If this Mac replaces another one of yours, it waits, and shows an authorisation code (in Terminal, a fingerprint). Type that on your
  team's web page, signed in. Or read it to your operator in person or on a call, not in a chat:
  somebody who got into your chat could send their own instead, and get your tasks.

If it stops halfway, do the same again: it goes on where it was. If the 10 minutes are over and
this Mac is not connected yet, get a new code.

| To | In the app | Or in Terminal |
| --- | --- | --- |
| See whether it works | Open Factory Runner | `factory runner status` |
| Turn it off, or on again | **Stop**, **Start** | `factory runner background off`, `factory runner background on` |
| Update it | **Update to ...**, which appears when there is a newer version. The menu bar icon then has an arrow | `factory runner update`, if you installed it in Terminal |
| Sign in to Claude again, when that has expired | **Sign in to Claude...** | `factory runner login` |
| Have it in the menu bar | **Show in the menu bar** | |
| Use your team's new address | Click **Change…** beside the address | `factory runner move <address>` |
| Change to another team's control plane | The same, with the key and a code from its Connect page | `factory runner unenroll`, then its install command |
| Leave the control plane | | `factory runner unenroll` |

Terminal knows the `factory` command in windows that you open after the installation.

**On Linux** with KVM, Intel or ARM, use the Terminal way. The runner does not stay on in the
background by itself there: leave `factory runner start` open.

**Without a control plane,** install it in Terminal and leave out everything after
`install.sh | sh`. Setup then asks which repositories it may work on, and you give it tasks
yourself:

```sh
factory runner task start <owner/repo> "Say what this repository does"
factory runner task watch <the id it printed>
```

### Remove the runner

- **The app:** press **Stop**, switch off "Show in the menu bar", quit it and move Factory Runner
  from Applications to the Trash. Then, in Terminal:
  `sudo rm -f /usr/local/bin/factory /usr/local/bin/factory-runner`.
- **Installed in Terminal:** `factory runner background off`, then
  `rm ~/.local/bin/factory ~/.local/bin/factory-runner`.

Your sign-in, tasks and the image are in `~/.mindstack-factory`; delete that folder too if you
want them gone.

## Part 2: run the control plane

For the operator. The program is for everybody. **Its source code is private since January 2027,** so links to
that repository open only for people with access to it.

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
tap=foobatman/homebrew-factory
version=$(curl -fsSL https://raw.githubusercontent.com/$tap/main/Formula/factory-control-plane.rb | sed -n 's/^  version "\(.*\)"$/\1/p')
base=https://github.com/$tap/releases/download/control-plane-v$version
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
factory control-plane user password dana     # their password for the web page, shown once
```

They sign in at http://127.0.0.1:8081 on the control plane's computer, get their install command
there and approve a Mac that replaces another one. For people on other computers, the web page needs
an https address too: `-web-url`, see
[Settings](https://github.com/foobatman/mindstack-factory-control-plane#settings). There is also a
[newer web page](https://github.com/foobatman/mindstack-factory-ui#readme), a server of its own.

**Without the web page,** make the install command yourself:

```sh
factory control-plane enroll-code dana       # prints their install command
factory control-plane runner list            # "connected", once they have used it
```

Send it privately: whoever uses it first gets that person's tasks. A Mac that replaces another one
waits until you run `factory control-plane runner approve` with the fingerprint that its owner reads
out to you.

[Every step, and what to do if somebody else used the code](https://github.com/foobatman/mindstack-factory-control-plane/blob/main/docs/enrolling.md)

### Give it work

On the web page, or in Terminal:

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
[the runner](https://github.com/foobatman/mindstack-factory-runner#readme),
[the control plane](https://github.com/foobatman/mindstack-factory-control-plane#readme) or
[the web UI](https://github.com/foobatman/mindstack-factory-ui#readme).

## What is here

| File | What it is |
| --- | --- |
| `factory` | The command. `factory runner ...` runs `factory-runner ...`, the way git runs its subcommands |
| `install.sh` | Installs and updates the runner in Terminal. The Mac app is made in the runner's repository |
| `Formula/` | The Homebrew packages: `factory`, and `factory-control-plane`, which the control plane's release writes |

The [releases](https://github.com/foobatman/homebrew-factory/releases) here have the programs of both parts, put there by their
repositories' `make release`: `runner-v...`, which is always the latest one, and `control-plane-v...`.

Each part has its own version: `factory version`, `factory runner version`,
`factory control-plane version`.
