# CLAUDE.md

The `factory` launcher, the runner's installer and the Homebrew tap. `make test` for every
change; it needs no Mac.

- `install.sh` runs on people's Macs from `main`: **merging a change to it, or to `factory`,
  releases it to runner users at once.** It must work with every earlier installation, need
  no administrator, and change nothing until all downloads are checked.
- Plain POSIX `sh`, and only tools that macOS has.
- After a change to `factory`, raise `version` in it, and `version`, `url` and `sha256` in
  `Formula/factory.rb`. Once merged, `make release` tags it, which Homebrew needs. Only when
  the developer asks.
- The runner's Mac installer has a copy of `factory`, from the commit named in `packaging/pkg.sh` of
  the runner repository. After a change to `factory`, move that commit too.
- The releases here hold the programs of the runner (`runner-v...`) and the control plane (`control-plane-v...`), and their
  `make release` writes them. The latest release must be the runner's: its app and `install.sh` download that one. So
  never make a release for a tag of `factory`.
- Do not edit `Formula/factory-control-plane.rb`: the control plane's `make release` writes it.
- The README is for people who are not developers. Keep part 1 free of jargon. It describes what
  is released: a change that needs a new release of a part is merged after that release.
