T_TITLE="StorageClass, default class, dynamic PVC"; T_LEVEL=2; T_DOMAIN="Storage"; T_PTS=6; T_NS=t14
t_setup(){ mkns t14; }
t_clean(){ kubectl delete sc fast --ignore-not-found >/dev/null 2>&1; kubectl annotate sc standard storageclass.kubernetes.io/is-default-class=true --overwrite >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
1. Create StorageClass `fast`: provisioner rancher.io/local-path, volumeBindingMode WaitForFirstConsumer,
   reclaimPolicy Delete, allowVolumeExpansion true.
2. Make `fast` the DEFAULT StorageClass and make sure `standard` is no longer default.
3. Namespace t14: PVC `data` (200Mi, ReadWriteOnce) WITHOUT storageClassName, and Pod `user` (busybox:1.36, sleep 3600)
   mounting it at /data. The claim must end up Bound using class `fast`.
EOF
}
t_check(){
  eq "fast: WaitForFirstConsumer" WaitForFirstConsumer kubectl get sc fast -o 'jsonpath={.volumeBindingMode}'
  eq "fast: allowVolumeExpansion" true kubectl get sc fast -o 'jsonpath={.allowVolumeExpansion}'
  eq "fast is default" true kubectl get sc fast -o 'jsonpath={.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}'
  f(){ [[ $(kubectl get sc standard -o 'jsonpath={.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}') != true ]]; }
  chk "standard no longer default" f
  eq "pvc uses class fast" fast kubectl -n t14 get pvc data -o 'jsonpath={.spec.storageClassName}'
  eq "pvc Bound" Bound kubectl -n t14 get pvc data -o 'jsonpath={.status.phase}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: fast, annotations: {storageclass.kubernetes.io/is-default-class: "true"}}
provisioner: rancher.io/local-path
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Delete
allowVolumeExpansion: true
Y
kubectl patch sc standard -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'
cat <<Y | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: data, namespace: t14}
spec: {accessModes: [ReadWriteOnce], resources: {requests: {storage: 200Mi}}}
---
apiVersion: v1
kind: Pod
metadata: {name: user, namespace: t14}
spec:
  containers: [{name: c, image: busybox:1.36, command: ["sleep","3600"], volumeMounts: [{name: d, mountPath: /data}]}]
  volumes: [{name: d, persistentVolumeClaim: {claimName: data}}]
Y
EOF
}
