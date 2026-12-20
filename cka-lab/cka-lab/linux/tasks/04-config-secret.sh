T_TITLE="ConfigMap, Secret, env and volume"; T_LEVEL=1; T_DOMAIN="Workloads"; T_PTS=5; T_NS=t04
t_setup(){ mkns t04; }
t_task(){ cat <<'EOF'
Namespace t04.
1. ConfigMap `app-config` with LOG_LEVEL=debug and MODE=prod.
2. Secret `db-creds` (generic) with user=admin and pass=S3cret!
3. Pod `cfg-pod` (busybox:1.36, command: sleep 3600) that
   - loads ALL keys of app-config as environment variables
   - mounts secret db-creds READ-ONLY at /etc/db
EOF
}
t_check(){
  eq "configmap LOG_LEVEL=debug" debug kubectl -n t04 get cm app-config -o 'jsonpath={.data.LOG_LEVEL}'
  f(){ [[ $(kubectl -n t04 get secret db-creds -o 'jsonpath={.data.pass}' | base64 -d) == 'S3cret!' ]]; }
  chk "secret pass=S3cret!" f
  eq "pod Running" Running kubectl -n t04 get pod cfg-pod -o 'jsonpath={.status.phase}'
  eq "env MODE from configmap" prod kubectl -n t04 exec cfg-pod -- printenv MODE
  eq "secret file /etc/db/user" admin kubectl -n t04 exec cfg-pod -- cat /etc/db/user
  eq "secret mount is readOnly" true kubectl -n t04 get pod cfg-pod -o 'jsonpath={.spec.containers[0].volumeMounts[?(@.mountPath=="/etc/db")].readOnly}'
}
t_solution(){ cat <<'EOF'
kubectl -n t04 create cm app-config --from-literal=LOG_LEVEL=debug --from-literal=MODE=prod
kubectl -n t04 create secret generic db-creds --from-literal=user=admin --from-literal=pass='S3cret!'
cat <<Y | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata: {name: cfg-pod, namespace: t04}
spec:
  containers:
  - name: c
    image: busybox:1.36
    command: ["sleep","3600"]
    envFrom: [{configMapRef: {name: app-config}}]
    volumeMounts: [{name: db, mountPath: /etc/db, readOnly: true}]
  volumes: [{name: db, secret: {secretName: db-creds}}]
Y
EOF
}
