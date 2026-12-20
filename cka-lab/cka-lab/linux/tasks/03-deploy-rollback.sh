T_TITLE="Rolling update, rollback, scale"; T_LEVEL=1; T_DOMAIN="Workloads"; T_PTS=4; T_NS=t03
t_setup(){ mkns t03; kubectl -n t03 create deploy shop --image=nginx:1.25 --replicas=2 >/dev/null; waitdep t03 shop
  kubectl -n t03 set image deploy/shop nginx=nginx:1.99.99 >/dev/null; }
t_task(){ cat <<'EOF'
Namespace t03, Deployment `shop`. Someone pushed a bad image and the rollout is stuck.
1. Roll the Deployment back to its previous (working) revision.
2. Scale it to 4 replicas.
3. Configure the rolling update strategy: maxSurge=2, maxUnavailable=0.
EOF
}
t_check(){
  eq "image is back to nginx:1.25" nginx:1.25 kubectl -n t03 get deploy shop -o 'jsonpath={.spec.template.spec.containers[0].image}'
  eq "4 replicas available" 4 kubectl -n t03 get deploy shop -o 'jsonpath={.status.availableReplicas}'
  eq "maxSurge=2" 2 kubectl -n t03 get deploy shop -o 'jsonpath={.spec.strategy.rollingUpdate.maxSurge}'
  eq "maxUnavailable=0" 0 kubectl -n t03 get deploy shop -o 'jsonpath={.spec.strategy.rollingUpdate.maxUnavailable}'
}
t_solution(){ cat <<'EOF'
kubectl -n t03 rollout undo deploy/shop
kubectl -n t03 scale deploy/shop --replicas=4
kubectl -n t03 patch deploy shop -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":2,"maxUnavailable":0}}}}'
kubectl -n t03 rollout status deploy/shop
EOF
}
