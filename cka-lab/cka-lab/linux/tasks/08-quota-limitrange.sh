T_TITLE="ResourceQuota + LimitRange"; T_LEVEL=2; T_DOMAIN="Workloads & Scheduling"; T_PTS=5; T_NS=t08
t_setup(){ mkns t08; }
t_task(){ cat <<'EOF'
Namespace t08.
1. ResourceQuota `team-quota`: pods=5, requests.cpu=1, requests.memory=1Gi, limits.cpu=2, limits.memory=2Gi
2. LimitRange `defaults`: container defaultRequest cpu=100m memory=64Mi, default (limit) cpu=200m memory=128Mi
3. Create pod `qpod` (nginx:1.27) WITHOUT any resources in its spec and show that it is admitted with the defaults.
EOF
}
t_check(){
  eq "quota pods=5" 5 kubectl -n t08 get quota team-quota -o 'jsonpath={.spec.hard.pods}'
  eq "quota requests.cpu=1" 1 kubectl -n t08 get quota team-quota -o 'jsonpath={.spec.hard.requests\.cpu}'
  eq "quota limits.memory=2Gi" 2Gi kubectl -n t08 get quota team-quota -o 'jsonpath={.spec.hard.limits\.memory}'
  eq "limitrange default cpu=200m" 200m kubectl -n t08 get limitrange defaults -o 'jsonpath={.spec.limits[0].default.cpu}'
  eq "limitrange defaultRequest memory=64Mi" 64Mi kubectl -n t08 get limitrange defaults -o 'jsonpath={.spec.limits[0].defaultRequest.memory}'
  eq "qpod got request cpu=100m" 100m kubectl -n t08 get pod qpod -o 'jsonpath={.spec.containers[0].resources.requests.cpu}'
}
t_solution(){ cat <<'EOF'
kubectl -n t08 create quota team-quota --hard=pods=5,requests.cpu=1,requests.memory=1Gi,limits.cpu=2,limits.memory=2Gi
cat <<Y | kubectl apply -f -
apiVersion: v1
kind: LimitRange
metadata: {name: defaults, namespace: t08}
spec:
  limits:
  - type: Container
    defaultRequest: {cpu: 100m, memory: 64Mi}
    default: {cpu: 200m, memory: 128Mi}
Y
kubectl -n t08 run qpod --image=nginx:1.27
EOF
}
