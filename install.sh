#!/bin/sh
# Installs the factory runner on an Apple silicon Mac, or on Linux with KVM, or updates
# it, and sets it up.
# It needs no administrator password and no Homebrew.
#   curl -fsSL https://raw.githubusercontent.com/foobatman/homebrew-factory/main/install.sh | sh -s -- [arguments of "factory runner setup"]
# Everything is in a function that the last line calls, so a script that was cut
# short does nothing.
set -eu

fail() { echo "install: $1" >&2; exit 1; }

get() { # <address> <file>
  curl -fsSL --proto '=https,file' --retry 3 "$1" -o "$2" || fail "could not download $1. Check the internet connection and try again"
}

# Puts a file in place in one step, so a running or half-copied program is never seen.
put() { # <file> <name>
  cp "$1" "$bin/.$2.new"
  chmod 755 "$bin/.$2.new"
  mv -f "$bin/.$2.new" "$bin/$2"
}

main() {
  launcher=${FACTORY_LAUNCHER_URL:-https://raw.githubusercontent.com/foobatman/homebrew-factory/main/factory}
  release=${FACTORY_RUNNER_URL:-https://github.com/foobatman/mindstack-factory-runner/releases/latest/download}
  # The terminal by its own name, such as /dev/ttys003. Signing in to Claude waits for
  # input in a way that macOS refuses for /dev/tty. Without a terminal it is "?" or "??".
  terminal=${FACTORY_TTY:-/dev/$(ps -o tty= -p $$ | tr -d ' ')}
  bin=$HOME/.local/bin

  profile=$HOME/.profile
  case $(uname -sm) in
    "Darwin arm64") platform=darwin-arm64 profile=$HOME/.zprofile ;;
    "Linux x86_64") platform=linux-amd64 ;;
    "Linux aarch64" | "Linux arm64") platform=linux-arm64 ;;
    *) fail "this needs a Mac with Apple silicon (M1 or later), or Linux" ;;
  esac
  archive=factory-runner-$platform.tar.gz
  [ "$(id -u)" != 0 ] || fail "run this as yourself, without sudo"
  for name in factory factory-runner; do
    [ ! -L "$bin/$name" ] || fail "$bin/$name is a link, probably to a build of your own. Remove it first: rm $bin/$name"
  done
  if [ ! -d "${FACTORY_HOME:-$HOME/.mindstack-factory}" ]; then
    free=$(df -Pk "$HOME" | awk 'NR == 2 { print int($4 / 1048576) }')
    [ "$free" -ge 20 ] || fail "this needs 20 GB of free disk space, and there are $free GB"
  fi

  kvm=${FACTORY_KVM:-/dev/kvm}
  case $platform in
    linux-*) [ -w "$kvm" ] || fail "this needs KVM, and you cannot use $kvm. If it is there, run: sudo usermod -aG kvm $(id -un), and sign in again" ;;
  esac

  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  echo "Downloading the factory runner..."
  get "$launcher" "$work/factory"
  get "$release/SHA256SUMS" "$work/SHA256SUMS"
  get "$release/$archive" "$work/$archive"
  # Not every Linux has shasum, and not every Mac has sha256sum.
  if command -v sha256sum >/dev/null; then sum=sha256sum; else sum="shasum -a 256"; fi
  # Nothing that is installed changes before all of this has passed.
  grep " $archive\$" "$work/SHA256SUMS" > "$work/sum" || fail "the release has no checksum for $archive"
  (cd "$work" && $sum -c sum >/dev/null 2>&1) || fail "the download is damaged: its checksum is wrong. Try again"
  tar -xzf "$work/$archive" -C "$work" factory-runner || fail "the download is damaged"
  sh -n "$work/factory" || fail "the download is damaged"
  version=$("$work/factory-runner" version) || fail "the runner does not start on this computer"

  mkdir -p "$bin"
  put "$work/factory" factory
  put "$work/factory-runner" factory-runner
  echo "Installed factory runner $version in $bin."

  case ":$PATH:" in
    *":$bin:"*) ;;
    *)
      # shellcheck disable=SC2016 # for the shell that reads it later
      line='export PATH="$HOME/.local/bin:$PATH"'
      if ! grep -qxF "$line" "$profile" 2>/dev/null; then
        printf '\n# Added by the factory installer\n%s\n' "$line" >> "$profile"
      fi
      echo "The factory command works in terminal windows that you open from now on."
      PATH=$bin:$PATH
      export PATH
      ;;
  esac

  if [ -n "${FACTORY_INSTALL_ONLY:-}" ]; then return; fi
  # Standard input is this script, so the questions are asked at the terminal.
  if ! (: < "$terminal") 2>/dev/null; then
    echo "To finish, run this in a terminal: factory runner setup $*"
    return
  fi
  "$bin/factory" runner setup "$@" < "$terminal" ||
    fail "setup is not finished. To go on, run the same command again, or: factory runner setup"
}

main "$@"
