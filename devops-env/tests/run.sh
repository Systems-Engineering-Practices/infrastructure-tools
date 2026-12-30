#!/usr/bin/env bash
# Tests for devops-env. INSTALL_TEST=1 also sets up a fresh Ubuntu container, which downloads a lot.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

passed=0 failed=0 skipped=0

run() {
  local name=$1
  shift
  if "$@" >"$work/log" 2>&1; then
    echo "PASS  $name"
    passed=$((passed + 1))
  else
    echo "FAIL  $name"
    sed 's/^/      /' "$work/log"
    failed=$((failed + 1))
  fi
}

skip() {
  echo "SKIP  $1"
  skipped=$((skipped + 1))
}

has() {
  command -v "$1" >/dev/null 2>&1
}

# Succeeds only when the command exits with the given code.
exits() {
  local want=$1 got=0
  shift
  "$@" || got=$?
  [[ $got -eq $want ]]
}

# reported <log> <name>...: every name has a status line.
reported() {
  local log=$1 name
  shift
  for name in "$@"; do
    grep -qE "^(ok|missing|manual) +$name( |:|$)" "$log" || {
      echo "no status for $name"
      cat "$log"
      return 1
    }
  done
}

scripts=(tools.sh tests/run.sh)
for script in "${scripts[@]}"; do
  run "syntax: $script" bash -n "$script"
done
docker_ready=false
has docker && docker info >/dev/null 2>&1 && docker_ready=true
if has shellcheck; then
  run "shellcheck" shellcheck "${scripts[@]}"
elif [[ $docker_ready == true ]]; then
  run "shellcheck" docker run --rm -v "$PWD:/mnt" koalaman/shellcheck:stable "${scripts[@]}"
else
  skip "shellcheck (no shellcheck or docker)"
fi

run "unknown action is refused" exits 2 bash tools.sh remove
run "unknown cloud is refused" exits 2 bash tools.sh check ibm
BIN_DIR=$work/empty bash tools.sh check claude codex >"$work/check.log" 2>&1
run "check reports every tool" reported "$work/check.log" tofu terragrunt kubectl kustomize helm glab codemie claude codex
run "check installs nothing" test ! -e "$work/empty"

if [[ ${INSTALL_TEST:-} != 1 || $docker_ready != true ]]; then
  skip "fresh Ubuntu setup (set INSTALL_TEST=1, needs docker)"
else
  # A plain user with sudo, like a new WSL distribution. There is no systemd in a container.
  cat >"$work/fresh.sh" <<'EOF'
set -e
apt-get update -qq
apt-get install -y -qq sudo >/dev/null
useradd -m dev
echo 'dev ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/dev
su - dev -c 'bash /devops-env/tools.sh install claude codex' || true
echo '--- second run'
su - dev -c 'bash /devops-env/tools.sh install claude codex' || true
EOF
  docker run --rm -v "$PWD:/devops-env:ro" -v "$work/fresh.sh:/fresh.sh:ro" ubuntu:24.04 bash /fresh.sh >"$work/fresh.log" 2>&1
  sed -n '/^--- second run/,$p' "$work/fresh.log" >"$work/second.log"
  run "fresh Ubuntu: every tool works after setup" reported "$work/second.log" \
    docker node tofu terragrunt kubectl kustomize helm glab codemie claude codex
  run "fresh Ubuntu: only systemd parts are left to do" exits 0 bash -c \
    '! grep -E "^(manual|missing)" "$1" | grep -vE "docker daemon|k3s needs systemd"' _ "$work/second.log"
  run "fresh Ubuntu: second run installs nothing" exits 1 grep -q '^install ' "$work/second.log"
fi

echo
echo "passed=$passed failed=$failed skipped=$skipped"
[[ $failed -eq 0 ]]
