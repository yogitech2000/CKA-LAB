T_TITLE="Node labels + nodeAffinity"; T_LEVEL=2; T_DOMAIN="Workloads & Scheduling"; T_PTS=5; T_NS=t09
t_setup(){ mkns t09; }
t_clean(){ kubectl label node cka-worker2 disk- >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
1. Label node cka-worker2 with disk=ssd.
2. In namespace t09 create Deployment `ssd-app` (nginx:1.27, 3 replicas) that MUST be scheduled only on nodes
   with disk=ssd, using requiredDuringSchedulingIgnoredDuringExecution nodeAffinity (not nodeSelector).
EOF
}
t_check(){
  eq "node cka-worker2 labelled disk=ssd" ssd kubectl get node cka-worker2 -o 'jsonpath={.metadata.labels.disk}'
  eq "3 replicas available" 3 kubectl -n t09 get deploy ssd-app -o 'jsonpath={.status.availableReplicas}'
  eq "all pods on cka-worker2" cka-worker2 bash -c "kubectl -n t09 get pods -l app=ssd-app -o 'jsonpath={.items[*].spec.nodeName}' | tr ' ' '\n' | sort -u"
  has "uses requiredDuringScheduling nodeAffinity" requiredDuringScheduling kubectl -n t09 get deploy ssd-app -o yaml
}
t_solution(){ cat <<'EOF'
kubectl label node cka-worker2 disk=ssd
kubectl -n t09 create deploy ssd-app --image=nginx:1.27 --replicas=3 --dry-run=client -o yaml > d.yaml
# under spec.template.spec add:
#   affinity: {nodeAffinity: {requiredDuringSchedulingIgnoredDuringExecution: {nodeSelectorTerms: [{matchExpressions: [{key: disk, operator: In, values: [ssd]}]}]}}}
kubectl apply -f d.yaml
EOF
}
