T_TITLE="Pods, labels, env, sorting"; T_LEVEL=1; T_DOMAIN="Workloads"; T_PTS=4; T_NS=t01
t_setup(){ mkns t01; for p in old1 old2 old3; do kubectl -n t01 run $p --image=nginx:1.27 >/dev/null; sleep 1; done; }
t_task(){ cat <<'EOF'
Namespace: t01
1. Create a pod `web`: image nginx:1.27, label tier=frontend, env var APP_ENV=prod, containerPort 80.
2. Save the names of ALL pods in t01 (including web), oldest first by creation time, one per line,
   names only (no "pod/" prefix), to /opt/cka/01/pods.txt
EOF
}
t_check(){
  eq "pod web is Running" Running kubectl -n t01 get pod web -o 'jsonpath={.status.phase}'
  eq "image is nginx:1.27" nginx:1.27 kubectl -n t01 get pod web -o 'jsonpath={.spec.containers[0].image}'
  eq "label tier=frontend" frontend kubectl -n t01 get pod web -o 'jsonpath={.metadata.labels.tier}'
  eq "env APP_ENV=prod" prod kubectl -n t01 get pod web -o 'jsonpath={.spec.containers[0].env[?(@.name=="APP_ENV")].value}'
  f(){ diff <(kubectl -n t01 get pods --sort-by=.metadata.creationTimestamp -o name | sed 's#pod/##') /opt/cka/01/pods.txt; }
  chk "pods.txt lists all pods oldest-first" f
}
t_solution(){ cat <<'EOF'
kubectl -n t01 run web --image=nginx:1.27 --port=80 --labels=tier=frontend --env=APP_ENV=prod
kubectl -n t01 get pods --sort-by=.metadata.creationTimestamp -o name | sed 's#pod/##' > /opt/cka/01/pods.txt
EOF
}
