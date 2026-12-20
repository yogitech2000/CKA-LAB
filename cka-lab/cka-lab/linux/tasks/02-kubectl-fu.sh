T_TITLE="kubectl output-fu (sort, jsonpath)"; T_LEVEL=1; T_DOMAIN="Troubleshooting"; T_PTS=5; T_NS="t02 t02b"
t_setup(){ mkns t02 t02b
  for x in "a 3Gi" "b 1Gi" "c 2Gi"; do set -- $x
    kubectl apply -f - >/dev/null <<Y
apiVersion: v1
kind: PersistentVolume
metadata: {name: fu-pv-$1}
spec: {capacity: {storage: $2}, accessModes: [ReadWriteOnce], hostPath: {path: /tmp/fu-$1}}
Y
  done
  kubectl -n t02 run p1 --image=nginx:1.27 --labels=env=prod >/dev/null; kubectl -n t02 run p2 --image=nginx:1.27 --labels=env=dev >/dev/null
  kubectl -n t02 run p3 --image=nginx:1.27 --labels=env=prod >/dev/null; kubectl -n t02b run p4 --image=nginx:1.27 --labels=env=prod >/dev/null
  kubectl -n t02 create secret generic creds --from-literal=password=Sup3rS3cret >/dev/null; }
t_clean(){ kubectl delete pv fu-pv-a fu-pv-b fu-pv-c --ignore-not-found --wait=false; }
t_task(){ cat <<'EOF'
1. Save the names of all PersistentVolumes sorted by capacity (smallest first), one per line, names only
   -> /opt/cka/02/pv.txt
2. Save node name + kubelet version of every node with custom columns whose headers are NODE and KUBELET
   -> /opt/cka/02/nodes.txt
3. Save the names of pods labelled env=prod in ALL namespaces (names only, any order) -> /opt/cka/02/prod.txt
4. Decode the `password` key of secret `creds` in namespace t02 and save the plain text -> /opt/cka/02/pw.txt
EOF
}
t_check(){
  f(){ diff <(kubectl get pv --sort-by=.spec.capacity.storage -o name | sed 's#.*/##') /opt/cka/02/pv.txt; }
  chk "pv.txt sorted by capacity" f
  chk "nodes.txt has NODE/KUBELET header" grep -Eq '^NODE +KUBELET' /opt/cka/02/nodes.txt
  eq "nodes.txt lists 3 nodes" 3 grep -c cka- /opt/cka/02/nodes.txt
  g(){ diff <(sort /opt/cka/02/prod.txt) <(kubectl get pods -A -l env=prod -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort); }
  chk "prod.txt = pods with env=prod (all namespaces)" g
  eq "pw.txt has decoded password" Sup3rS3cret cat /opt/cka/02/pw.txt
}
t_solution(){ cat <<'EOF'
kubectl get pv --sort-by=.spec.capacity.storage -o name | sed 's#.*/##' > /opt/cka/02/pv.txt
kubectl get nodes -o custom-columns=NODE:.metadata.name,KUBELET:.status.nodeInfo.kubeletVersion > /opt/cka/02/nodes.txt
kubectl get pods -A -l env=prod -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' > /opt/cka/02/prod.txt
kubectl -n t02 get secret creds -o jsonpath='{.data.password}' | base64 -d > /opt/cka/02/pw.txt
EOF
}
