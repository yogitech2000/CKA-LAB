T_TITLE="kubectl is down: broken kube-apiserver"; T_LEVEL=4; T_DOMAIN="Troubleshooting"; T_PTS=9; T_DISRUPT=1; T_NS=
t_clean(){ if nx $CP "grep -q 127.0.0.1:2381 /etc/kubernetes/manifests/kube-apiserver.yaml" >/dev/null 2>&1; then nx $CP "sed -i 's#127.0.0.1:2381#127.0.0.1:2379#' /etc/kubernetes/manifests/kube-apiserver.yaml"; sleep 40; fi; true; }
t_setup(){ nx $CP "sed -i 's#--etcd-servers=https://127.0.0.1:2379#--etcd-servers=https://127.0.0.1:2381#' /etc/kubernetes/manifests/kube-apiserver.yaml"; sleep 5; }
t_task(){ cat <<'EOF'
Suddenly every kubectl command fails ("connection refused"). The control plane node is cka-control-plane (cka ssh cp).
Find the cause with crictl / logs (kubectl is useless for now) and restore the cluster.
Done when `kubectl get nodes` shows 3 Ready nodes and the kube-apiserver pod is Running.
EOF
}
t_check(){
  chk "kubectl works" kubectl get nodes
  eq "kube-apiserver Running" Running kubectl -n kube-system get pod -l component=kube-apiserver -o 'jsonpath={.items[0].status.phase}'
  eq "3 nodes Ready" 3 bash -c "kubectl get nodes --no-headers | grep -c ' Ready'"
  chk "manifest points at etcd :2379" nx $CP "grep -q 'etcd-servers=https://127.0.0.1:2379' /etc/kubernetes/manifests/kube-apiserver.yaml"
}
t_solution(){ cat <<'EOF'
cka ssh cp
  crictl ps -a | grep kube-apiserver               # Exited / restarting
  crictl logs <container-id> 2>&1 | tail           # "connection refused ... 127.0.0.1:2381"  (etcd listens on 2379)
  vim /etc/kubernetes/manifests/kube-apiserver.yaml   # --etcd-servers=https://127.0.0.1:2379
  # wait ~1 min, then: kubectl get nodes
EOF
}
