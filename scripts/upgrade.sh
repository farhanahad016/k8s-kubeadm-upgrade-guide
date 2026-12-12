#!/usr/bin/env bash
# Menu-driven kubeadm upgrade. Run as root on the control plane.
# Needs key-based SSH (root) from the control plane to each worker.
set -euo pipefail
export KUBECONFIG=/etc/kubernetes/admin.conf

die() { echo "ERROR: $*" >&2; exit 1; }
minor_of() { kubectl get node "$1" -o jsonpath='{.status.nodeInfo.kubeletVersion}' | cut -d. -f2; }

# Runs locally and (via declare -f) on workers.
install_kubeadm() {
  mkdir -p /etc/apt/keyrings
  curl -fsSL "https://pkgs.k8s.io/core:/stable:/v$1/deb/Release.key" \
    | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v$1/deb/ /" \
    > /etc/apt/sources.list.d/kubernetes.list
  apt-get update
  VERSION=$(apt-cache madison kubeadm | awk 'NR==1{print $3}')
  [[ $VERSION == "$1".* ]] || { echo "No kubeadm $1 package found" >&2; return 1; }
  apt-mark unhold kubeadm
  apt-get install -y "kubeadm=$VERSION"
  apt-mark hold kubeadm
}

install_kubelet() {
  apt-mark unhold kubelet kubectl
  apt-get install -y "kubelet=$VERSION" "kubectl=$VERSION"
  apt-mark hold kubelet kubectl
  systemctl daemon-reload
  systemctl restart kubelet
}

backup() {
  local stamp dir=/root/etcd-backups
  stamp=$(date +%F-%H%M%S)
  mkdir -p "$dir"
  kubectl -n kube-system exec "etcd-$CP" -- etcdctl \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt \
    --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key \
    snapshot save "/var/lib/etcd/snapshot-$stamp.db"
  mv "/var/lib/etcd/snapshot-$stamp.db" "$dir/"
  cp -a /etc/kubernetes "$dir/kubernetes-$stamp"
}

# Wait until the API server answers (it restarts after "kubeadm upgrade apply").
wait_api() {
  local i
  for i in {1..60}; do
    kubectl get --raw /readyz >/dev/null 2>&1 && return 0
    echo "Waiting for API server... ($i/60)"
    sleep 5
  done
  die "API server not ready after 5 minutes"
}

finish_node() {
  kubectl uncordon "$1"
  kubectl wait --for=condition=Ready "node/$1" --timeout=300s
}

upgrade_cp() {
  if (( $(minor_of "$CP") == TARGET_MINOR )); then
    echo "$CP kubelet is already on $TARGET, skipping."
    return
  fi
  backup
  install_kubeadm "$TARGET"
  kubeadm upgrade plan
  kubeadm upgrade apply "v${VERSION%-*}" -y
  wait_api
  kubectl drain "$CP" --ignore-daemonsets --delete-emptydir-data
  install_kubelet
  finish_node "$CP"
}

upgrade_worker() {
  local node=$1 ip script
  wait_api
  ip=$(kubectl get node "$node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
  ssh -o BatchMode=yes "root@$ip" true || die "Cannot SSH to $node ($ip)"
  kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data
  script="set -euo pipefail
$(declare -f install_kubeadm install_kubelet)
install_kubeadm $TARGET
kubeadm upgrade node
install_kubelet"
  ssh "root@$ip" "bash -c $(printf %q "$script")" </dev/null
  # give the restarted kubelet time to report its new version
  for _ in {1..30}; do
    (( $(minor_of "$node") == TARGET_MINOR )) && break
    sleep 5
  done
  (( $(minor_of "$node") == TARGET_MINOR )) || die "$node did not report $TARGET; left cordoned"
  finish_node "$node"
}

[[ $EUID -eq 0 ]] || die "Run as root"
CP=$(hostname)
kubectl get node "$CP" >/dev/null || die "Run this on the control plane"
mapfile -t WORKERS < <(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}')

kubectl get nodes
read -rp "Target minor version (e.g. 1.31): " TARGET
[[ $TARGET =~ ^1\.[0-9]+$ ]] || die "Use the form 1.31"
TARGET_MINOR=${TARGET#1.}
CURRENT=$(minor_of "$CP")
(( TARGET_MINOR == CURRENT || TARGET_MINOR == CURRENT + 1 )) \
  || die "Control plane is on 1.$CURRENT; go one minor at a time"
for w in "${WORKERS[@]}"; do
  (( $(minor_of "$w") >= TARGET_MINOR - 1 )) || die "$w is too far behind; upgrade it first"
done

echo "1) Control plane only"
echo "2) Control plane + one worker"
echo "3) Control plane + all workers"
read -rp "Choice: " CHOICE
SELECTED=()
case $CHOICE in
  1) ;;
  2) select w in "${WORKERS[@]}"; do [[ -n $w ]] && break; done
     [[ -n ${w:-} ]] || die "No worker selected"
     SELECTED=("$w") ;;
  3) SELECTED=("${WORKERS[@]}") ;;
  *) die "Invalid choice" ;;
esac

read -rp "Upgrade to $TARGET now? Snapshots taken? [y/N] " OK
[[ $OK == [yY] ]] || exit 0

upgrade_cp
for w in "${SELECTED[@]}"; do upgrade_worker "$w"; done
kubectl get nodes
