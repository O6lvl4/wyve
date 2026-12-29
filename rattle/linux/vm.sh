#!/bin/bash
# The start script of a machine that builds the official Rattle, which takes four to six hours. It works as a user of
# its own, and says how far it is in /srv/wyve/state. Nothing here needs a key or an account.
set -euo pipefail
[ -e /srv/wyve/state ] && exit 0
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq git gcc clang llvm python3 curl xz-utils
useradd --create-home --shell /bin/bash builder
install -d -o builder /srv/wyve
cat > /srv/wyve/work.sh <<'WORK'
set -euo pipefail
cd /srv/wyve
trap 'echo "failed: line $LINENO" > state' ERR
echo "tools" > state
curl -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
. ~/.cargo/env
git init -q official; cd official
git fetch -q --depth 1 https://github.com/anthropics/rattle 3237c1496bb7566637d2bacf51c67d8c984d4e56
git checkout -q FETCH_HEAD
cd rattle
(cd ../antt && rustup target add x86_64-unknown-linux-musl)
echo "bootstrap" > /srv/wyve/state
./bootstrap.sh
sha256sum build/rattle > /srv/wyve/rattle.sha256
echo "ready" > /srv/wyve/state
WORK
chown builder /srv/wyve/work.sh
sudo -u builder -H bash /srv/wyve/work.sh > /srv/wyve/build.log 2>&1
