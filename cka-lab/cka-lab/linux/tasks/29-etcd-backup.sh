T_TITLE="etcd snapshot backup"; T_LEVEL=4; T_DOMAIN="Cluster Architecture"; T_PTS=7; T_NS=t29
t_setup(){ mkns t29; kubectl -n t29 create cm precious --from-literal=value=gold >/dev/null; nx $CP "rm -f /opt/etcd-backup.db"; }
t_task(){ cat <<'EOF'
Take a snapshot of the cluster's etcd and store it at /opt/etcd-backup.db ON THE CONTROL-PLANE NODE (cka ssh cp).
Find the endpoint and certificate flags yourself (look at the etcd static pod manifest / describe the etcd pod).
Then verify the snapshot with the status command.
EOF
}
t_check(){
  chk "/opt/etcd-backup.db exists" nx $CP "test -s /opt/etcd-backup.db"
  f(){ [[ $(nx $CP "etcdutl snapshot status /opt/etcd-backup.db -w json" | jq '.totalKey') -gt 100 ]]; }
  chk "snapshot is valid (etcdutl status)" f
  chk "snapshot is fresh: contains ConfigMap 'precious'" nx $CP "grep -qa precious /opt/etcd-backup.db"
}
t_solution(){ cat <<'EOF'
kubectl -n kube-system describe pod etcd-cka-control-plane | grep -E 'listen-client|cert|key|trusted'   # find flags
cka ssh cp
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt --key=/etc/kubernetes/pki/etcd/server.key \
    snapshot save /opt/etcd-backup.db
  etcdutl snapshot status /opt/etcd-backup.db -w table
EOF
}
