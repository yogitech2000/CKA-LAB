T_TITLE="Node maintenance: cordon and drain"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=6; T_NS=t27
t_setup(){ mkns t27; kubectl -n t27 create deploy spread --image=nginx:1.27 --replicas=6 >/dev/null
  kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: cache, namespace: t27}
spec:
  replicas: 2
  selector: {matchLabels: {app: cache}}
  template:
    metadata: {labels: {app: cache}}
    spec:
      containers: [{name: c, image: "nginx:1.27", volumeMounts: [{name: tmp, mountPath: /tmp/cache}]}]
      volumes: [{name: tmp, emptyDir: {}}]
---
apiVersion: v1
kind: Pod
metadata: {name: lonely, namespace: t27}
spec:
  nodeName: cka-worker2
  containers: [{name: c, image: "nginx:1.27"}]
Y
  waitdep t27 spread; waitdep t27 cache; }
t_clean(){ kubectl uncordon cka-worker2 >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
Node cka-worker2 needs maintenance (namespace t27 has a Deployment with emptyDir pods, plus an unmanaged pod `lonely`).
1. BEFORE draining, save the names of the t27 pods currently on cka-worker2 -> /opt/cka/27/before.txt
2. Drain cka-worker2 so it is empty of workload pods (it also runs DaemonSet pods). Leave the node cordoned.
All Deployments in t27 must be fully available on the remaining nodes afterwards.
EOF
}
t_check(){
  eq "node is cordoned" true kubectl get node cka-worker2 -o 'jsonpath={.spec.unschedulable}'
  f(){ ! kubectl -n t27 get pods -o 'jsonpath={.items[*].spec.nodeName}' | grep -qw cka-worker2; }
  chk "no t27 pods left on cka-worker2" f
  eq "spread: 6 available" 6 kubectl -n t27 get deploy spread -o 'jsonpath={.status.availableReplicas}'
  eq "cache: 2 available" 2 kubectl -n t27 get deploy cache -o 'jsonpath={.status.availableReplicas}'
  chk "before.txt lists lonely" grep -q lonely /opt/cka/27/before.txt
}
t_solution(){ cat <<'EOF'
kubectl -n t27 get pods --field-selector spec.nodeName=cka-worker2 -o name | sed 's#pod/##' > /opt/cka/27/before.txt
kubectl drain cka-worker2 --ignore-daemonsets --delete-emptydir-data --force
kubectl get nodes        # SchedulingDisabled
EOF
}
