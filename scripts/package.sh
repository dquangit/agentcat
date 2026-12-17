#!/bin/bash
# Builds the release download, for Apple silicon and Intel: dist/AgentCat.tar.gz and its checksum.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf dist
mkdir -p dist/AgentCat
scripts/bundle.sh "$PWD/dist/AgentCat" --arch arm64 --arch x86_64
cd dist
if LC_ALL=C grep -raqF "$HOME" AgentCat; then
  echo "The build contains paths from your home folder. Not packaging it." >&2
  exit 1
fi
COPYFILE_DISABLE=1 tar --no-xattrs --uid 0 --gid 0 --uname "" --gname "" -czf AgentCat.tar.gz AgentCat
shasum -a 256 AgentCat.tar.gz | tee AgentCat.tar.gz.sha256
# Only the download stays: a second copy of the app here can be launched by mistake in place of the installed one.
rm -rf AgentCat
