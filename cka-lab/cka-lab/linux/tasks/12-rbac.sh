T_TITLE="RBAC: Role, ClusterRole, bindings"; T_LEVEL=2; T_DOMAIN="Cluster Architecture"; T_PTS=6; T_NS=t12
t_setup(){ mkns t12; }
t_clean(){ kubectl delete clusterrole node-viewer --ignore-not-found; kubectl delete clusterrolebinding view-nodes --ignore-not-found; }
t_task(){ cat <<'EOF'
Namespace t12.
1. ServiceAccount `dev-sa`.
2. Role `pod-reader`: get, list, watch on pods. RoleBinding `read-pods` binds it to dev-sa (namespace t12 only).
3. ClusterRole `node-viewer`: get, list on nodes. ClusterRoleBinding `view-nodes` binds it to dev-sa.
Verify with `kubectl auth can-i ... --as=system:serviceaccount:t12:dev-sa`.
dev-sa must NOT be able to delete pods, nor list pods in other namespaces.
EOF
}
t_check(){
  A="--as=system:serviceaccount:t12:dev-sa"
  eq "can list pods in t12" yes kubectl auth can-i list pods -n t12 $A
  eq "can watch pods in t12" yes kubectl auth can-i watch pods -n t12 $A
  eq "cannot delete pods in t12" no kubectl auth can-i delete pods -n t12 $A
  eq "cannot list pods in default" no kubectl auth can-i list pods -n default $A
  eq "can list nodes (cluster-wide)" yes kubectl auth can-i list nodes $A
  eq "cannot delete nodes" no kubectl auth can-i delete nodes $A
}
t_solution(){ cat <<'EOF'
kubectl -n t12 create sa dev-sa
kubectl -n t12 create role pod-reader --verb=get,list,watch --resource=pods
kubectl -n t12 create rolebinding read-pods --role=pod-reader --serviceaccount=t12:dev-sa
kubectl create clusterrole node-viewer --verb=get,list --resource=nodes
kubectl create clusterrolebinding view-nodes --clusterrole=node-viewer --serviceaccount=t12:dev-sa
EOF
}
