.PHONY: test release

test:
	./test.sh

# Tags the launcher's version, which its Homebrew formula downloads. It asks first.
release: test
	@test -z "$$(git status --porcelain)" && git fetch -q origin main && test "$$(git rev-parse HEAD)" = "$$(git rev-parse origin/main)" || { echo "needs a clean, up-to-date main" >&2; exit 1; }
	@v=v$$(./factory version); printf 'Publish factory %s? [y/N] ' $$v; read a; test "$$a" = y && git tag $$v && git push origin $$v
