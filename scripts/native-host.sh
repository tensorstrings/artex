# Sourced by the bootstrap and CLI. The compiler emits host-specific runtime IR;
# an inherited setting for a different machine must not select its syscall ABI.
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) export AX_HOST=darwin-arm64 ;;
  Linux-x86_64) export AX_HOST=linux-x86_64 ;;
  *) echo "Artex: native builds require x86-64 Linux or Apple Silicon macOS" >&2; exit 2 ;;
esac
