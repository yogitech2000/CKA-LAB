T_TITLE="Static PV, PVC and a pod using it"; T_LEVEL=2; T_DOMAIN="Storage"; T_PTS=6; T_NS=t13
t_setup(){ mkns t13; }
t_clean(){ kubectl delete pv pv-log --ignore-not-found --wait=false; }
t_task(){ cat <<'EOF'
1. PersistentVolume `pv-log`: 1Gi, ReadWriteOnce, hostPath /mnt/pv-log (type DirectoryOrCreate),
   storageClassName `manual`, persistentVolumeReclaimPolicy Retain.
2. In namespace t13 PVC `pvc-log`: 500Mi, ReadWriteOnce, storageClassName `manual` - it must bind to pv-log.
3. Pod `writer` (busybox:1.36) mounts the PVC at /data and runs: sh -c 'echo hello > /data/hello.txt; sleep 3600'
EOF
}
t_check(){
  eq "pv-log is Bound" Bound kubectl get pv pv-log -o 'jsonpath={.status.phase}'
  eq "reclaim policy Retain" Retain kubectl get pv pv-log -o 'jsonpath={.spec.persistentVolumeReclaimPolicy}'
  eq "pvc bound to pv-log" pv-log kubectl -n t13 get pvc pvc-log -o 'jsonpath={.spec.volumeName}'
  eq "pod writer Running" Running kubectl -n t13 get pod writer -o 'jsonpath={.status.phase}'
  eq "file written on volume" hello kubectl -n t13 exec writer -- cat /data/hello.txt
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: {name: pv-log}
spec:
  capacity: {storage: 1Gi}
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  persistentVolumeReclaimPolicy: Retain
  hostPath: {path: /mnt/pv-log, type: DirectoryOrCreate}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: pvc-log, namespace: t13}
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  resources: {requests: {storage: 500Mi}}
---
apiVersion: v1
kind: Pod
metadata: {name: writer, namespace: t13}
spec:
  containers:
  - name: w
    image: busybox:1.36
    command: ["sh","-c","echo hello > /data/hello.txt; sleep 3600"]
    volumeMounts: [{name: d, mountPath: /data}]
  volumes: [{name: d, persistentVolumeClaim: {claimName: pvc-log}}]
Y
EOF
}
