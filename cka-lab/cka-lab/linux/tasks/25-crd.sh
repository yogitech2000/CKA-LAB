T_TITLE="CRDs and custom resources"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=6; T_NS=t25
t_setup(){ mkns t25
  kubectl apply -f - >/dev/null <<'Y'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata: {name: backups.lab.example.com}
spec:
  group: lab.example.com
  scope: Namespaced
  names: {plural: backups, singular: backup, kind: Backup, shortNames: [bk]}
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              schedule: {type: string, description: "Cron schedule of the backup"}
              retention: {type: integer, description: "Number of backups to keep"}
---
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata: {name: restores.lab.example.com}
spec:
  group: lab.example.com
  scope: Namespaced
  names: {plural: restores, singular: restore, kind: Restore}
  versions:
  - name: v1
    served: true
    storage: true
    schema: {openAPIV3Schema: {type: object, x-kubernetes-preserve-unknown-fields: true}}
---
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata: {name: widgets.other.io}
spec:
  group: other.io
  scope: Namespaced
  names: {plural: widgets, singular: widget, kind: Widget}
  versions:
  - name: v1
    served: true
    storage: true
    schema: {openAPIV3Schema: {type: object, x-kubernetes-preserve-unknown-fields: true}}
Y
  kubectl wait --for=condition=Established crd/backups.lab.example.com crd/restores.lab.example.com crd/widgets.other.io --timeout=60s >/dev/null; }
t_clean(){ kubectl delete crd backups.lab.example.com restores.lab.example.com widgets.other.io --ignore-not-found >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
Some operators installed CRDs.
1. List the names of all CRDs in API group lab.example.com (one per line, names only) -> /opt/cka/25/crds.txt
2. In namespace t25 create a custom resource of kind Backup named `nightly` with
   spec.schedule "0 2 * * *" and spec.retention 7
3. Use `kubectl explain` to document the field spec.retention of the Backup resource -> /opt/cka/25/explain.txt
EOF
}
t_check(){
  f(){ grep -q '^backups.lab.example.com$' /opt/cka/25/crds.txt && grep -q '^restores.lab.example.com$' /opt/cka/25/crds.txt && ! grep -q widgets /opt/cka/25/crds.txt; }
  chk "crds.txt has exactly the lab.example.com CRDs" f
  eq "Backup nightly retention=7" 7 kubectl -n t25 get backup nightly -o 'jsonpath={.spec.retention}'
  eq "Backup nightly schedule" "0 2 * * *" kubectl -n t25 get backup nightly -o 'jsonpath={.spec.schedule}'
  chk "explain.txt documents retention" grep -qi retention /opt/cka/25/explain.txt
}
t_solution(){ cat <<'EOF'
kubectl get crd -o name | grep lab.example.com | sed 's#.*/##' > /opt/cka/25/crds.txt
cat <<Y | kubectl apply -f -
apiVersion: lab.example.com/v1
kind: Backup
metadata: {name: nightly, namespace: t25}
spec: {schedule: "0 2 * * *", retention: 7}
Y
kubectl explain backup.spec.retention > /opt/cka/25/explain.txt
EOF
}
