T_TITLE="Fix four broken workloads"; T_LEVEL=4; T_DOMAIN="Troubleshooting"; T_PTS=12; T_NS=t34
t_setup(){ mkns t34; kubectl apply -f - <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: web, namespace: t34}
spec:
  replicas: 1
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec: {containers: [{name: nginx, image: "nginx:1.27x"}]}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: worker, namespace: t34}
spec:
  replicas: 1
  selector: {matchLabels: {app: worker}}
  template:
    metadata: {labels: {app: worker}}
    spec:
      containers:
      - name: main
        image: busybox:1.36
        command: ["sh","-c","echo $JOB_NAME; sleep 3600"]
        env: [{name: JOB_NAME, valueFrom: {configMapKeyRef: {name: job-config, key: name}}}]
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: api, namespace: t34}
spec:
  replicas: 1
  selector: {matchLabels: {app: api}}
  template:
    metadata: {labels: {app: api}}
    spec:
      containers:
      - name: nginx
        image: nginx:1.27
        resources: {requests: {cpu: "64", memory: 64Mi}}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: frontend, namespace: t34}
spec:
  replicas: 1
  selector: {matchLabels: {app: frontend}}
  template:
    metadata: {labels: {app: frontend}}
    spec: {containers: [{name: nginx, image: "nginx:1.27"}]}
---
apiVersion: v1
kind: Service
metadata: {name: frontend, namespace: t34}
spec: {selector: {app: front-end}, ports: [{port: 80}]}
Y
}
t_task(){ cat <<'EOF'
Namespace t34 contains four things that do not work: Deployments `web`, `worker`, `api` and `frontend`
(plus Service `frontend`). Diagnose each (describe / logs / events) and fix it WITHOUT deleting the namespace:
 - web, worker and api must each have 1 available replica
 - Service `frontend` must have an endpoint
Hint for `worker`: the app expects a ConfigMap `job-config` with key `name` (use value: nightly).
Hint for `api`: the node cannot satisfy that CPU request; use 100m instead.
EOF
}
t_check(){
  eq "web available" 1 kubectl -n t34 get deploy web -o 'jsonpath={.status.availableReplicas}'
  eq "worker available" 1 kubectl -n t34 get deploy worker -o 'jsonpath={.status.availableReplicas}'
  eq "api available" 1 kubectl -n t34 get deploy api -o 'jsonpath={.status.availableReplicas}'
  eq "frontend deployment available" 1 kubectl -n t34 get deploy frontend -o 'jsonpath={.status.availableReplicas}'
  has "service frontend has an endpoint" '[0-9]' kubectl -n t34 get endpoints frontend -o 'jsonpath={.subsets[0].addresses[0].ip}'
  chk "worker config comes from job-config" kubectl -n t34 get cm job-config
}
t_solution(){ cat <<'EOF'
kubectl -n t34 get pods                                     # ImagePullBackOff / CreateContainerConfigError / Pending
kubectl -n t34 set image deploy/web nginx=nginx:1.27
kubectl -n t34 create cm job-config --from-literal=name=nightly       # worker recovers on its own after a restart:
kubectl -n t34 rollout restart deploy/worker
kubectl -n t34 set resources deploy/api --requests=cpu=100m
kubectl -n t34 patch svc frontend -p '{"spec":{"selector":{"app":"frontend"}}}'
EOF
}
