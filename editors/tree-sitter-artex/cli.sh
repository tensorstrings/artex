# cli.sh - sourced by corpus-check.sh and build-nvim.sh: the one place the tree-sitter CLI
# version is pinned, so a new release cannot change CI's answer. To move it, change the number,
# then run `generate`, `test` and ./corpus-check.sh.
TS_CLI_VERSION=0.27.3
ts() { npx --yes "tree-sitter-cli@$TS_CLI_VERSION" "$@"; }
