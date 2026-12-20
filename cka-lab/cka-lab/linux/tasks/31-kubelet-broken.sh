T_TITLE="Worker node NotReady: broken kubelet"; T_LEVEL=4; T_DOMAIN="Troubleshooting"; T_PTS=8; T_DISRUPT=1; T_NS=
t_clean(){ nx $W1 "sed -i 's#ca-old.crt#ca.crt#' /var/lib/kubelet/config.yaml; systemctl restart kubelet" >/dev/null 2>&1; true; }
t_setup(){ nx $W1 "sed -i 's#clientCAFile: .*#clientCAFile: /etc/kubernetes/pki/ca-old.crt#' /var/lib/kubelet/config.yaml; systemctl restart kubelet" >/dev/null 2>&1
  for i in {1..30}; do [[ $(kubectl get node $W1 -o 'jsonpath={.status.conditions[?(@.type=="Ready")].status}') != True ]] && break; sleep 5; done; }
t_task(){ cat <<'EOF'
Node cka-worker shows NotReady. Find out why (cka ssh w1; systemctl / journalctl are your friends) and fix it
so the node becomes Ready again. Do not recreate the node.
EOF
}
t_check(){
  eq "node cka-worker is Ready" True kubectl get node cka-worker -o 'jsonpath={.status.conditions[?(@.type=="Ready")].status}'
  chk "kubelet service is active" nx $W1 "systemctl is-active --quiet kubelet"
}
t_solution(){ cat <<'EOF'
kubectl get nodes; kubectl describe node cka-worker | grep -A5 Conditions
cka ssh w1
  systemctl status kubelet --no-pager ; journalctl -u kubelet --no-pager | tail -20     # "unable to load client CA file ..."
  grep -n clientCAFile /var/lib/kubelet/config.yaml                                      # wrong file name
  sed -i 's#ca-old.crt#ca.crt#' /var/lib/kubelet/config.yaml && systemctl restart kubelet
EOF
}
