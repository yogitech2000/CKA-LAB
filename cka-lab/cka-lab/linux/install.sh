#!/usr/bin/env bash
# Runs INSIDE the isolated "cka-lab" WSL distro (as root). Nothing here touches Windows.
set -euo pipefail
KUBECTL_VERSION=${KUBECTL_VERSION:-v1.34.0}
KIND_VERSION=${KIND_VERSION:-v0.30.0}
ETCD_VERSION=${ETCD_VERSION:-v3.6.4}
export DEBIAN_FRONTEND=noninteractive
echo "== waiting for systemd"; for i in {1..30}; do systemctl is-system-running >/dev/null 2>&1 && break; state=$(systemctl is-system-running 2>/dev/null || true); [[ $state == running || $state == degraded ]] && break; sleep 2; done
echo "== apt packages"
apt-get update -y
apt-get install -y --no-install-recommends ca-certificates curl wget jq git vim nano tmux bash-completion openssl docker.io iptables conntrack python3 less dnsutils netcat-openbsd iproute2 unzip coreutils
systemctl enable --now docker
echo "== kubectl $KUBECTL_VERSION, kind $KIND_VERSION, etcd tools $ETCD_VERSION, helm"
curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
curl -fsSLo /usr/local/bin/kind "https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-amd64"
chmod +x /usr/local/bin/kubectl /usr/local/bin/kind
curl -fsSL "https://github.com/etcd-io/etcd/releases/download/${ETCD_VERSION}/etcd-${ETCD_VERSION}-linux-amd64.tar.gz" | tar xz -C /tmp
install -m755 /tmp/etcd-${ETCD_VERSION}-linux-amd64/etcdctl /tmp/etcd-${ETCD_VERSION}-linux-amd64/etcdutl /usr/local/bin/
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
install -m755 /opt/cka-lab/cka /usr/local/bin/cka
mkdir -p /opt/cka
cat > /root/.vimrc <<'Y'
set expandtab tabstop=2 shiftwidth=2 softtabstop=2 autoindent number
Y
grep -q "CKA lab" /root/.bashrc || cat >> /root/.bashrc <<'Y'
# --- CKA lab (same helpers you should set up in the real exam) ---
source /usr/share/bash-completion/bash_completion
source <(kubectl completion bash)
alias k=kubectl
complete -o default -F __start_kubectl k
export do="--dry-run=client -o yaml"
export now="--force --grace-period=0"
export EDITOR=vim
cd /opt/cka 2>/dev/null
echo "CKA lab ready. Type: cka   (cka list | cka start 1)"
Y
echo "== install finished"
