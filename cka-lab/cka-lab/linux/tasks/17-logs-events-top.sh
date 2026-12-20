T_TITLE="Logs, events and kubectl top"; T_LEVEL=2; T_DOMAIN="Troubleshooting"; T_PTS=5; T_NS=t17
t_setup(){ mkns t17; kubectl apply -f - <<'Y'
apiVersion: v1
kind: Pod
metadata: {name: logger, namespace: t17}
spec:
  containers:
  - {name: ok, image: busybox:1.36, command: ["sh","-c","while true; do echo all good; sleep 2; done"]}
  - name: err
    image: busybox:1.36
    command: ["sh","-c"]
    args:
    - |
      i=0; while true; do i=$((i+1)); if [ $((i%2)) -eq 0 ]; then echo "ERROR job $i failed"; else echo "INFO job $i ok"; fi; sleep 1; done
---
apiVersion: v1
kind: Pod
metadata: {name: cpu-hog, namespace: t17}
spec:
  containers: [{name: c, image: busybox:1.36, command: ["sh","-c","while true; do :; done"]}]
---
apiVersion: v1
kind: Pod
metadata: {name: idle, namespace: t17}
spec:
  containers: [{name: c, image: busybox:1.36, command: ["sleep","3600"]}]
Y
  waitpods t17; sleep 45; }
t_task(){ cat <<'EOF'
Namespace t17 (give `kubectl top` ~1 minute of data).
1. Save only the ERROR lines of container `err` of pod `logger` -> /opt/cka/17/err.log
2. Save all events of namespace t17 sorted by time (oldest first) -> /opt/cka/17/events.txt
3. Find which pod in t17 uses the most CPU and save its name -> /opt/cka/17/top.txt
EOF
}
t_check(){
  f(){ grep -q ERROR /opt/cka/17/err.log && ! grep -qv ERROR /opt/cka/17/err.log; }
  chk "err.log contains only ERROR lines" f
  chk "events.txt has events" grep -q Scheduled /opt/cka/17/events.txt
  eq "top.txt = cpu-hog" cpu-hog cat /opt/cka/17/top.txt
}
t_solution(){ cat <<'EOF'
kubectl -n t17 logs logger -c err | grep ERROR > /opt/cka/17/err.log
kubectl -n t17 get events --sort-by=.lastTimestamp > /opt/cka/17/events.txt
kubectl -n t17 top pod --sort-by=cpu --no-headers | head -1 | awk '{print $1}' > /opt/cka/17/top.txt
EOF
}
