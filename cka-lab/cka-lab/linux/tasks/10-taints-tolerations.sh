T_TITLE="Taints and tolerations"; T_LEVEL=2; T_DOMAIN="Workloads & Scheduling"; T_PTS=6; T_NS=t10
t_setup(){ mkns t10; }
t_clean(){ kubectl taint node cka-worker dedicated- >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
1. Taint node cka-worker with dedicated=batch:NoSchedule
2. Namespace t10: Deployment `batch-app` (nginx:1.27, 2 replicas) that tolerates the taint AND runs only on cka-worker
   (use nodeSelector kubernetes.io/hostname=cka-worker).
3. Namespace t10: Deployment `normal-app` (nginx:1.27, 3 replicas) with no toleration - none of its pods may land on cka-worker.
EOF
}
t_check(){
  eq "taint dedicated=batch:NoSchedule" NoSchedule kubectl get node cka-worker -o 'jsonpath={.spec.taints[?(@.key=="dedicated")].effect}'
  eq "batch-app 2 available" 2 kubectl -n t10 get deploy batch-app -o 'jsonpath={.status.availableReplicas}'
  eq "batch-app only on cka-worker" cka-worker bash -c "kubectl -n t10 get pods -l app=batch-app -o 'jsonpath={.items[*].spec.nodeName}' | tr ' ' '\n' | sort -u"
  eq "normal-app 3 available" 3 kubectl -n t10 get deploy normal-app -o 'jsonpath={.status.availableReplicas}'
  f(){ ! kubectl -n t10 get pods -l app=normal-app -o 'jsonpath={.items[*].spec.nodeName}' | grep -qw cka-worker; }
  chk "normal-app avoids cka-worker" f
}
t_solution(){ cat <<'EOF'
kubectl taint nodes cka-worker dedicated=batch:NoSchedule
kubectl -n t10 create deploy batch-app --image=nginx:1.27 --replicas=2 --dry-run=client -o yaml > b.yaml
# add under spec.template.spec:
#   nodeSelector: {kubernetes.io/hostname: cka-worker}
#   tolerations: [{key: dedicated, operator: Equal, value: batch, effect: NoSchedule}]
kubectl apply -f b.yaml
kubectl -n t10 create deploy normal-app --image=nginx:1.27 --replicas=3
EOF
}
