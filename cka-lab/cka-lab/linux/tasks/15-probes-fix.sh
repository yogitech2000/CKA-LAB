T_TITLE="Fix broken readiness/liveness probes"; T_LEVEL=2; T_DOMAIN="Troubleshooting"; T_PTS=5; T_NS=t15
t_setup(){ mkns t15; kubectl apply -f - <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: probe-app, namespace: t15}
spec:
  replicas: 2
  selector: {matchLabels: {app: probe-app}}
  template:
    metadata: {labels: {app: probe-app}}
    spec:
      containers:
      - name: nginx
        image: nginx:1.27
        ports: [{containerPort: 80}]
        readinessProbe: {httpGet: {path: /healthz, port: 8080}, periodSeconds: 3}
        livenessProbe: {tcpSocket: {port: 8081}, initialDelaySeconds: 5, periodSeconds: 5}
Y
}
t_task(){ cat <<'EOF'
Namespace t15, Deployment `probe-app` (nginx listening on port 80): the pods are never Ready and keep restarting.
Fix the Deployment: readiness probe = HTTP GET / on port 80, liveness probe = TCP check on port 80.
Both replicas must become available and stop restarting.
EOF
}
t_check(){
  eq "2 replicas available" 2 kubectl -n t15 get deploy probe-app -o 'jsonpath={.status.availableReplicas}'
  eq "readiness path /" / kubectl -n t15 get deploy probe-app -o 'jsonpath={.spec.template.spec.containers[0].readinessProbe.httpGet.path}'
  eq "readiness port 80" 80 kubectl -n t15 get deploy probe-app -o 'jsonpath={.spec.template.spec.containers[0].readinessProbe.httpGet.port}'
  eq "liveness tcp port 80" 80 kubectl -n t15 get deploy probe-app -o 'jsonpath={.spec.template.spec.containers[0].livenessProbe.tcpSocket.port}'
}
t_solution(){ cat <<'EOF'
kubectl -n t15 describe pod -l app=probe-app | tail -20        # find the probe failures in Events
kubectl -n t15 edit deploy probe-app                              # readinessProbe path: /  port: 80 ; livenessProbe tcpSocket port: 80
kubectl -n t15 rollout status deploy/probe-app
EOF
}
