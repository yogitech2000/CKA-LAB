T_TITLE="etcd restore from snapshot"; T_LEVEL=4; T_DOMAIN="Cluster Architecture"; T_PTS=10; T_DISRUPT=1; T_NS=t30
t_setup(){ mkns t30; kubectl -n t30 create cm restore-me --from-literal=v=1 >/dev/null
  nx $CP "rm -f /opt/etcd-snapshot-previous.db; etcdctl $ETCD_FLAGS snapshot save /opt/etcd-snapshot-previous.db" >/dev/null
  kubectl -n t30 delete cm restore-me >/dev/null; kubectl -n t30 create cm after-snapshot --from-literal=v=2 >/dev/null; }
t_task(){ cat <<'EOF'
Disaster: ConfigMap `restore-me` (namespace t30) was deleted by mistake. A snapshot taken BEFORE that exists on the
control-plane node at /opt/etcd-snapshot-previous.db  (ConfigMap `after-snapshot` was created later and must disappear
again, proving a real restore).
Restore the cluster state from the snapshot into a NEW data directory (e.g. /var/lib/etcd-restore) and make the etcd
static pod use it. Work on the control-plane node (cka ssh cp). etcd 3.6: use `etcdutl snapshot restore`.
Expected duration of API downtime: ~1-2 minutes. Afterwards the cluster must be healthy.
EOF
}
t_check(){
  eq "ConfigMap restore-me is back" 1 bash -c "kubectl -n t30 get cm restore-me --no-headers 2>/dev/null | wc -l"
  f(){ ! kubectl -n t30 get cm after-snapshot; }
  chk "ConfigMap after-snapshot is gone" f
  g(){ nx $CP "grep -B3 'name: etcd-data' /etc/kubernetes/manifests/etcd.yaml | grep 'path:' | grep -qv '/var/lib/etcd\$'"; }
  chk "etcd static pod uses a new data dir" g
  eq "etcd pod Running" Running kubectl -n kube-system get pod -l component=etcd -o 'jsonpath={.items[0].status.phase}'
  eq "3 nodes Ready" 3 bash -c "kubectl get nodes --no-headers | grep -c ' Ready'"
}
t_solution(){ cat <<'EOF'
cka ssh cp
  etcdutl snapshot restore /opt/etcd-snapshot-previous.db --data-dir /var/lib/etcd-restore     # use a NEW dir each time
  vim /etc/kubernetes/manifests/etcd.yaml      # volume "etcd-data": hostPath.path -> /var/lib/etcd-restore
  # kubelet recreates the etcd pod by itself; watch:  crictl ps | grep etcd
  exit
kubectl get pods -A        # API comes back after a minute or two
EOF
}
