T_TITLE="Init container + sidecar + shared volume"; T_LEVEL=1; T_DOMAIN="Workloads"; T_PTS=5; T_NS=t07
t_setup(){ mkns t07; }
t_task(){ cat <<'EOF'
Namespace t07. Create Pod `logger` with a shared emptyDir volume mounted at /var/log/app in every container:
- initContainer `init-wait` (busybox:1.36) writes the word ready into /var/log/app/init.txt
- container `app` (busybox:1.36) appends `date` to /var/log/app/app.log every 2 seconds
- sidecar `log-shipper` (busybox:1.36) runs `tail -F /var/log/app/app.log`
The pod must be Running with 2/2 containers ready and the sidecar's logs must show dates.
EOF
}
t_check(){
  eq "pod Running" Running kubectl -n t07 get pod logger -o 'jsonpath={.status.phase}'
  eq "initContainer init-wait exists" init-wait kubectl -n t07 get pod logger -o 'jsonpath={.spec.initContainers[0].name}'
  eq "init.txt says ready" ready kubectl -n t07 exec logger -c app -- cat /var/log/app/init.txt
  has "sidecar log-shipper shows dates" '[0-9]{4}' kubectl -n t07 logs logger -c log-shipper
  eq "uses emptyDir" "{}" kubectl -n t07 get pod logger -o 'jsonpath={.spec.volumes[0].emptyDir}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata: {name: logger, namespace: t07}
spec:
  volumes: [{name: logs, emptyDir: {}}]
  initContainers:
  - {name: init-wait, image: busybox:1.36, command: ["sh","-c","echo ready > /var/log/app/init.txt"], volumeMounts: [{name: logs, mountPath: /var/log/app}]}
  containers:
  - {name: app, image: busybox:1.36, command: ["sh","-c","while true; do date >> /var/log/app/app.log; sleep 2; done"], volumeMounts: [{name: logs, mountPath: /var/log/app}]}
  - {name: log-shipper, image: busybox:1.36, command: ["sh","-c","tail -F /var/log/app/app.log"], volumeMounts: [{name: logs, mountPath: /var/log/app}]}
Y
EOF
}
