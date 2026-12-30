#!/usr/bin/env bash
# Sets up a DevOps environment on Ubuntu, including a fresh WSL one. Safe to run again.
set -euo pipefail

# Pinned: change a version here, then run "tools.sh install".
TOFU_VERSION=1.13.14
TERRAGRUNT_VERSION=1.2.4
KUBECTL_VERSION=1.37.4
KUSTOMIZE_VERSION=5.8.3
HELM_VERSION=4.3.3
GLAB_VERSION=1.141.0
NODE_VERSION=26.15.1
NODE_MINIMUM=20.0.0
CODEMIE_VERSION=0.17.10
CLAUDE_VERSION=2.1.358
CODEX_VERSION=0.180.0
K3S_VERSION=v1.37.4+k3s1

BIN_DIR=${BIN_DIR:-$HOME/.local/bin}

usage() {
  echo "usage: tools.sh [check|install] [local|aws|azure|gcp] [claude] [codex]" >&2
  exit 2
}

action=check cloud=local optional=()
for arg in "$@"; do
  case $arg in
    check | install) action=$arg ;;
    local | aws | azure | gcp) cloud=$arg ;;
    claude | codex) optional+=("$arg") ;;
    *) usage ;;
  esac
done

die() {
  echo "tools.sh: $*" >&2
  exit 1
}

# Under sudo everything would land in root's home. The script asks for sudo itself.
[[ $EUID -ne 0 || -z ${SUDO_USER:-} ]] || die "run as your own user, not with sudo"

command -v apt-get >/dev/null || die "only Ubuntu and other apt-based systems are supported, including WSL"
case $(uname -m) in
  x86_64) arch=amd64 node_arch=x64 ;;
  aarch64 | arm64) arch=arm64 node_arch=arm64 ;;
  *) die "unsupported processor $(uname -m)" ;;
esac

path_had_bin_dir=false
[[ :$PATH: == *":$BIN_DIR:"* ]] && path_had_bin_dir=true
# WSL adds Windows programs to PATH. A Windows npm or az must not count as installed.
PATH=$(tr ':' '\n' <<<"$PATH" | grep -v '^/mnt/' | paste -sd:)
export PATH="$BIN_DIR:$PATH"

problems=0

ok() { echo "ok        $*"; }
info() { echo "info      $*"; }
manual() {
  echo "manual    $*"
  problems=1
}
# Reports a missing or old item. Succeeds when it should be installed now.
needed() {
  if [[ $action == install ]]; then
    echo "install   $*"
  else
    echo "missing   $*"
    problems=1
    return 1
  fi
}

as_root() {
  if [[ $EUID -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

apt_updated=false
apt_install() {
  if [[ $apt_updated == false ]]; then
    as_root apt-get update -qq
    apt_updated=true
  fi
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends "$@" >/dev/null
}

has_systemd() {
  [[ -d /run/systemd/system ]]
}

older() {
  [[ $1 != "$2" && $(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1) == "$1" ]]
}

first_version() {
  grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1
}

# Reads an npm command's version from its package.json. Running CodeMie to ask can update it.
package_json() {
  local dir
  dir=$(dirname "$(readlink -f "$(command -v "$1")")")
  while [[ $dir != / ]]; do
    if [[ -f $dir/package.json ]]; then
      echo "$dir/package.json"
      return
    fi
    dir=$(dirname "$dir")
  done
}

installed_version() {
  command -v "$1" >/dev/null 2>&1 || return 0
  {
    case $1 in
      tofu) tofu version ;;
      terragrunt) terragrunt --version ;;
      kubectl) kubectl version --client ;;
      kustomize) kustomize version ;;
      helm) helm version --short ;;
      glab) glab --version ;;
      node) node --version ;;
      codemie) grep -m 1 '"version"' "$(package_json codemie)" ;;
      claude) claude --version ;;
      codex) codex --version ;;
    esac
  } 2>/dev/null | first_version || true
}

verify() {
  local actual
  actual=$(sha256sum "$1" | cut -d' ' -f1)
  [[ -n $2 && $actual == "$2" ]] || die "checksum mismatch for $1"
}

fetch() {
  curl -fsSL -o "$2" "$1"
}

# download <tool> <version>: a subshell, so the temporary folder is always removed.
download() (
  tool=$1 v=$2
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  cd "$tmp"
  case $tool in
    tofu)
      base=https://github.com/opentofu/opentofu/releases/download/v$v
      file=tofu_${v}_linux_${arch}.tar.gz
      fetch "$base/$file" "$file"
      fetch "$base/tofu_${v}_SHA256SUMS" sums
      verify "$file" "$(awk -v f="$file" '$2 == f {print $1}' sums)"
      tar -xzf "$file" tofu
      binary=tofu
      ;;
    terragrunt)
      base=https://github.com/gruntwork-io/terragrunt/releases/download/v$v
      file=terragrunt_linux_${arch}
      fetch "$base/$file" "$file"
      fetch "$base/SHA256SUMS" sums
      verify "$file" "$(awk -v f="$file" '$2 == f {print $1}' sums)"
      binary=$file
      ;;
    kubectl)
      base=https://dl.k8s.io/release/v$v/bin/linux/$arch
      fetch "$base/kubectl" kubectl
      fetch "$base/kubectl.sha256" sums
      verify kubectl "$(cat sums)"
      binary=kubectl
      ;;
    kustomize)
      base=https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv$v
      file=kustomize_v${v}_linux_${arch}.tar.gz
      fetch "$base/$file" "$file"
      fetch "$base/checksums.txt" sums
      verify "$file" "$(awk -v f="$file" '$2 == f {print $1}' sums)"
      tar -xzf "$file" kustomize
      binary=kustomize
      ;;
    helm)
      file=helm-v$v-linux-$arch.tar.gz
      fetch "https://get.helm.sh/$file" "$file"
      fetch "https://get.helm.sh/$file.sha256sum" sums
      verify "$file" "$(cut -d' ' -f1 sums)"
      tar -xzf "$file"
      binary=linux-$arch/helm
      ;;
    glab)
      base=https://gitlab.com/gitlab-org/cli/-/releases/v$v/downloads
      file=glab_${v}_linux_${arch}.tar.gz
      fetch "$base/$file" "$file"
      fetch "$base/checksums.txt" sums
      verify "$file" "$(awk -v f="$file" '$2 == f {print $1}' sums)"
      tar -xzf "$file" bin/glab
      binary=bin/glab
      ;;
  esac
  mkdir -p "$BIN_DIR"
  install -m 755 "$binary" "$BIN_DIR/$tool"
)

install_node() (
  file=node-v$NODE_VERSION-linux-$node_arch.tar.gz
  dir=$(dirname "$BIN_DIR")/lib/nodejs
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  cd "$tmp"
  fetch "https://nodejs.org/dist/v$NODE_VERSION/$file" "$file"
  fetch "https://nodejs.org/dist/v$NODE_VERSION/SHASUMS256.txt" sums
  verify "$file" "$(awk -v f="$file" '$2 == f {print $1}' sums)"
  mkdir -p "$dir" "$BIN_DIR"
  tar -xzf "$file" -C "$dir"
  for command in node npm npx; do
    ln -sfn "$dir/${file%.tar.gz}/bin/$command" "$BIN_DIR/$command"
  done
)

install_npm() {
  local prefix
  prefix=$(npm prefix -g)
  # npm's own folder only if its programs are found: the Node installed here keeps them off PATH.
  [[ -w $prefix/lib/node_modules && :$PATH: == *":$prefix/bin:"* ]] || prefix=$(dirname "$BIN_DIR")
  npm install --global --prefix "$prefix" --no-fund --no-audit --loglevel=error "$1" >/dev/null
}

report_installed() {
  local tool=$1 want=$2 have
  hash -r
  have=$(installed_version "$tool")
  if [[ -z $have ]] || older "$have" "$want"; then
    manual "$tool is still ${have:-missing}: check for another copy at $(command -v "$tool" || echo 'none')"
  else
    ok "$tool $have"
  fi
}

# manage <tool> <version> [npm package]
manage() {
  local tool=$1 want=$2 package=${3:-} have
  have=$(installed_version "$tool")
  if [[ -n $have ]] && ! older "$have" "$want"; then
    ok "$tool $have"
    return
  fi
  needed "$tool $want${have:+ (have $have)}" || return 0
  if [[ -z $package ]]; then
    download "$tool" "$want"
  elif [[ $tool == claude && -n $have ]]; then
    # An installed Claude Code may not come from npm, so it updates itself.
    claude update
  else
    command -v npm >/dev/null 2>&1 || die "npm is missing, so $tool cannot be installed"
    install_npm "$package@$want"
  fi
  report_installed "$tool" "$want"
}

system_packages() {
  local missing=() package
  for package in ca-certificates curl git libatomic1; do
    dpkg -s "$package" >/dev/null 2>&1 || missing+=("$package")
  done
  if [[ ${#missing[@]} -eq 0 ]]; then
    ok "system packages"
  elif needed "system packages: ${missing[*]}"; then
    apt_install "${missing[@]}"
  fi
}

docker_engine() {
  if command -v docker >/dev/null 2>&1; then
    ok "docker"
  elif needed "docker (Ubuntu package docker.io)"; then
    apt_install docker.io docker-buildx
  else
    return 0
  fi

  if docker info >/dev/null 2>&1; then
    ok "docker daemon"
    return
  fi
  if ! has_systemd; then
    manual "docker daemon: enable systemd (add 'systemd=true' under [boot] in /etc/wsl.conf, run 'wsl --shutdown'), then run again"
    return
  fi
  if ! systemctl is-active --quiet docker && needed "start the docker service"; then
    as_root systemctl enable --now docker >/dev/null 2>&1
  fi
  # Membership of this group gives root-level access to the machine.
  if [[ $EUID -ne 0 ]] && getent group docker >/dev/null && [[ " $(id -nG) " != *" docker "* ]]; then
    if needed "add $(id -un) to the docker group"; then
      as_root usermod -aG docker "$(id -un)"
    fi
  fi
  if ! docker info >/dev/null 2>&1 && [[ $action == install ]]; then
    info "docker: close this terminal and open a new one so the group applies"
  fi
}

node_runtime() {
  local have
  have=$(installed_version node)
  if [[ -n $have ]] && ! older "$have" "$NODE_MINIMUM" && command -v npm >/dev/null 2>&1; then
    ok "node $have"
  elif needed "node $NODE_VERSION${have:+ (have $have)}"; then
    install_node
    report_installed node "$NODE_VERSION"
  fi
}

cluster_reachable() {
  command -v kubectl >/dev/null 2>&1 && kubectl version --request-timeout=5s >/dev/null 2>&1
}

# Lets kubectl work without sudo. An existing kubeconfig is never replaced.
copy_kubeconfig() {
  [[ -f /etc/rancher/k3s/k3s.yaml && ! -e $HOME/.kube/config ]] || return 0
  needed "kubeconfig for k3s in ~/.kube/config" || return 0
  mkdir -p "$HOME/.kube"
  as_root install -m 600 -o "$(id -un)" -g "$(id -gn)" /etc/rancher/k3s/k3s.yaml "$HOME/.kube/config"
}

install_k3s() (
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  fetch "https://raw.githubusercontent.com/k3s-io/k3s/${K3S_VERSION/+/%2B}/install.sh" "$tmp/install.sh"
  as_root env INSTALL_K3S_VERSION="$K3S_VERSION" sh "$tmp/install.sh"
)

# Any reachable cluster will do. k3s is installed only when there is none.
local_cluster() {
  if cluster_reachable; then
    ok "cluster reachable"
    return
  fi
  if ! command -v k3s >/dev/null 2>&1; then
    if ! has_systemd; then
      manual "k3s needs systemd: enable it (see above) and run again"
      return
    fi
    needed "k3s $K3S_VERSION (local Kubernetes)" || return 0
    install_k3s
  fi
  copy_kubeconfig
  if cluster_reachable; then
    ok "cluster reachable"
  else
    manual "cluster not reachable: check 'systemctl status k3s' and your KUBECONFIG"
  fi
}

# For programs that need a vendor installer: require <command> <where to get it>
require() {
  if command -v "$1" >/dev/null 2>&1; then
    ok "$1"
  else
    manual "$1: $2"
  fi
}

system_packages
docker_engine
node_runtime
manage tofu "$TOFU_VERSION"
manage terragrunt "$TERRAGRUNT_VERSION"
manage kubectl "$KUBECTL_VERSION"
manage kustomize "$KUSTOMIZE_VERSION"
manage helm "$HELM_VERSION"
manage glab "$GLAB_VERSION"
manage codemie "$CODEMIE_VERSION" @codemieai/code
for tool in "${optional[@]}"; do
  case $tool in
    claude) manage claude "$CLAUDE_VERSION" @anthropic-ai/claude-code ;;
    codex) manage codex "$CODEX_VERSION" @openai/codex ;;
  esac
done
case $cloud in
  local) local_cluster ;;
  aws) require aws https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html ;;
  azure) require az https://learn.microsoft.com/cli/azure/install-azure-cli-linux ;;
  gcp) require gcloud https://cloud.google.com/sdk/docs/install ;;
esac

if [[ $action == install ]]; then
  [[ $path_had_bin_dir == true ]] || info "open a new terminal, or run: export PATH=\"$BIN_DIR:\$PATH\""
  info "sign in once with: codemie setup, and for GitLab: glab auth login"
fi
exit "$problems"
