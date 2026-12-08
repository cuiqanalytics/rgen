#!/bin/sh
# install.sh — install rgen into ~/.local (no root needed). Linux and macOS, x86-64 or arm64.
#
#   curl -fsSL https://cuiqanalytics.github.io/rgen/install.sh | sh
#
# Re-running it replaces the previous install (upgrade in place). RGEN_URL overrides the
# download location (a file:// URL works too, for testing a local build).
# On Windows, use install.ps1 instead.
set -eu

repo="cuiqanalytics/rgen"
lib_dir="${HOME}/.local/lib/rgen"
bin_dir="${HOME}/.local/bin"

case "$(uname -s)/$(uname -m)" in
	Linux/x86_64|Linux/amd64)   platform=linux-x86_64 ;;
	Linux/aarch64|Linux/arm64)  platform=linux-arm64 ;;
	Darwin/arm64)               platform=macos-arm64 ;;
	Darwin/x86_64)              platform=macos-x86_64 ;;
	*) echo "rgen has no build for $(uname -s) $(uname -m)."
	   echo "Builds exist for Linux and macOS (x86-64, arm64) and Windows x86-64 (install.ps1)."
	   exit 1 ;;
esac
name="rgen-cli-${platform}"
url="${RGEN_URL:-https://github.com/${repo}/releases/latest/download/${name}.tar.gz}"

echo "Downloading ${url}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 --retry-delay 2 "$url" | tar xz -C "$tmp"

rm -rf "$lib_dir"
mkdir -p "$(dirname "$lib_dir")"
mv "$tmp/$name" "$lib_dir"

# rgen finds its libduckdb next to the real binary, so a plain symlink is enough
mkdir -p "$bin_dir"
ln -sf "$lib_dir/rgen" "$bin_dir/rgen"

echo "Installed to $lib_dir"
echo "Linked $bin_dir/rgen -> $lib_dir/rgen"

case ":$PATH:" in
	*":$bin_dir:"*) ;;
	*) echo "Add $bin_dir to your PATH (e.g. in ~/.bashrc or ~/.zshrc): export PATH=\"$bin_dir:\$PATH\"" ;;
esac

"$bin_dir/rgen" --version
echo "Try it: rgen run -n 10 -p \"uuid;name;email;city\" people.csv   (or rgen ui)"
