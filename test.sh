#!/bin/sh
# Tests the launcher and the installer with local files. It changes nothing outside a
# temporary folder.
set -eu
cd "$(dirname "$0")"
here=$(pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
failed=0
# check <name> <exit code> <text that must appear> <command...>
check() {
  name=$1 code=$2 want=$3
  shift 3
  got=0
  out=$("$@" 2>&1) || got=$?
  case $out in *"$want"*) found=yes ;; *) found=no ;; esac
  if [ "$got" != "$code" ] || [ $found = no ]; then
    echo "FAIL $name: exit $got, want $code and \"$want\" in: $out"
    failed=1
  fi
}
is() { if [ "$2" != "$3" ]; then echo "FAIL $1: \"$2\", want \"$3\""; failed=1; fi; }
program() { printf '#!/bin/sh\necho %s\nfor a in "$@"; do echo "<$a>"; done\nexit %s\n' "$2" "$3" > "$1"; chmod +x "$1"; }

# The launcher.
mkdir -p "$t/a dir" "$t/path"
cp factory "$t/a dir/factory"
program "$t/a dir/factory-runner" own 7
program "$t/path/factory-runner" other 7
program "$t/path/factory-control-plane" control 7
echo "not a program" > "$t/path/factory-notes"
f() { env PATH="$t/path:/usr/bin:/bin" "$t/a dir/factory" "$@"; }
check "its own folder first" 7 "own
<task>
<a  b>
<>" f runner task "a  b" ""
check "then PATH" 7 "control
<--help>" f control-plane --help
check "the list" 0 "  factory control-plane
  factory runner" f
check "a missing part" 127 '"setup" is not installed' f setup
check "not a program" 127 '"notes" is not installed' f notes
check "a path" 2 "bad part name" f ../x
check "an option" 2 "bad part name" f --verbose
version=$(sed -n 's/^version=//p' factory)
check "its version" 0 "$version" f version
is "the formula's version" "$(sed -n 's/^  version "\(.*\)"$/\1/p' Formula/factory.rb)" "$version"
is "the formula's address" "$(sed -n 's|^  url ".*/homebrew-factory/\(.*\)/factory"$|\1|p' Formula/factory.rb)" "v$version"
is "the formula's checksum" "$(sed -n 's/^  sha256 "\(.*\)"$/\1/p' Formula/factory.rb)" "$(shasum -a 256 factory | cut -d' ' -f1)"

# The installer, on a pretended Mac.
mkdir -p "$t/fake" "$t/release"
printf '#!/bin/sh\necho "${FAKE_UNAME:-Darwin arm64}"\n' > "$t/fake/uname"
chmod +x "$t/fake/uname"
release() { # <what the runner says>
  program "$t/release/factory-runner" "$1" 0
  (cd "$t/release" && rm -f ./*.tar.gz && tar -czf factory-runner-darwin-arm64.tar.gz factory-runner &&
    program factory-runner "$1 on Linux" 0 && tar -czf factory-runner-linux-amd64.tar.gz factory-runner &&
    cp factory-runner-linux-amd64.tar.gz factory-runner-linux-arm64.tar.gz &&
    shasum -a 256 ./*.tar.gz | sed 's# \./# #' > SHA256SUMS && rm factory-runner)
}
new_home() { rm -rf "$t/home"; mkdir -p "$t/home/.mindstack-factory"; }
# As people run it: the script is standard input.
install() {
  env PATH="$t/fake:/usr/bin:/bin" HOME="$t/home" FACTORY_HOME= FACTORY_TTY="${tty:-/dev/null}" \
    FACTORY_LAUNCHER_URL="file://$here/factory" FACTORY_RUNNER_URL="file://$t/release" "$@"
}
piped() { install sh -s -- "$@" < install.sh; }
runner() { "$t/home/.local/bin/factory" runner; }

release one
new_home
check "a new Mac" 0 "one
<setup>
<-url>
<https://x.example>
<CODE>" piped -url https://x.example CODE
check "it runs" 0 one runner
release two
check "again" 0 two piped
check "it was updated" 0 two runner
is "PATH is added once" "$(grep -c '^export PATH' "$t/home/.zprofile")" 1
check "an update does not set up" 0 "Installed factory runner" install env FACTORY_INSTALL_ONLY=1 sh -s < install.sh
case $out in *"<setup>"*) echo "FAIL an update ran setup"; failed=1 ;; esac
tty=$t/none
check "no terminal" 0 "run this in a terminal: factory runner setup CODE" piped CODE
tty=

# The sign-in needs the terminal by its own name: macOS cannot wait for input on /dev/tty.
new_home
cat > "$t/release/factory-runner" <<'RUNNER'
#!/bin/sh
if [ "$1" = version ]; then echo four; else echo "input is $(tty)"; fi
RUNNER
chmod +x "$t/release/factory-runner"
(cd "$t/release" && for p in darwin-arm64 linux-amd64 linux-arm64; do tar -czf factory-runner-$p.tar.gz factory-runner; done
  shasum -a 256 ./*.tar.gz | sed 's# \./# #' > SHA256SUMS && rm factory-runner)
in_terminal() {
  env PATH="$t/fake:/usr/bin:/bin" HOME="$t/home" FACTORY_HOME= FACTORY_LAUNCHER_URL="file://$here/factory" \
    FACTORY_RUNNER_URL="file://$t/release" python3 -c '
import os, pty, signal, sys
signal.alarm(20) # never hang
pid, fd = pty.fork()
if pid == 0:
    os.execvp("sh", ["sh", "-c", "sh -s < install.sh"])
while True:
    try:
        b = os.read(fd, 1024)
    except OSError: # Linux says so at the end
        break
    if not b:
        break
    os.write(1, b)
sys.exit(os.WEXITSTATUS(os.waitpid(pid, 0)[1]))'
}
check "setup gets the real terminal" 0 "input is /dev/" in_terminal
case $out in *"input is /dev/tty"[!s]*) echo "FAIL setup got /dev/tty: $out"; failed=1 ;; esac
release two
check "back to the release before" 0 two piped

release three
echo damage >> "$t/release/factory-runner-darwin-arm64.tar.gz"
check "a damaged download" 1 "checksum is wrong" piped
check "it changed nothing" 0 two runner
rm "$t/release/SHA256SUMS"
check "a missing file" 1 "could not download" piped
check "that changed nothing" 0 two runner
release three
check "another computer" 1 "needs a Mac with Apple silicon" install env FAKE_UNAME="Darwin x86_64" sh -s < install.sh
for machine in x86_64 aarch64; do
  new_home
  check "Linux without KVM" 1 "this needs KVM" install env FAKE_UNAME="Linux $machine" FACTORY_KVM="$t/none" sh -s < install.sh
  check "Linux $machine" 0 "Installed factory runner three on Linux" install env FAKE_UNAME="Linux $machine" FACTORY_KVM=/dev/null sh -s < install.sh
  is "PATH on Linux" "$(grep -c '^export PATH' "$t/home/.profile")" 1
done
ln -sf /usr/bin/true "$t/home/.local/bin/factory-runner"
check "a developer's link" 1 "is a link" piped
is "the link stays" "$(readlink "$t/home/.local/bin/factory-runner")" /usr/bin/true
new_home
head -c 2500 install.sh > "$t/short.sh"
install sh -s < "$t/short.sh" >/dev/null 2>&1 || true
is "a script cut short does nothing" "$(ls -A "$t/home")" .mindstack-factory

[ $failed = 0 ] && echo "all tests passed"
exit $failed
