T_TITLE="HorizontalPodAutoscaler (v2) with behavior"; T_LEVEL=2; T_DOMAIN="Workloads & Scheduling"; T_PTS=6; T_NS=t16
t_setup(){ mkns t16; kubectl -n t16 create deploy web --image=nginx:1.27 >/dev/null; kubectl -n t16 set resources deploy web --requests=cpu=100m,memory=64Mi --limits=cpu=200m,memory=128Mi >/dev/null; }
t_task(){ cat <<'EOF'
Namespace t16, Deployment `web` already exists (with CPU requests).
Create HPA `web-hpa` (autoscaling/v2) for it: min 2, max 6 replicas, target average CPU utilization 60%,
and a scale-down stabilization window of 60 seconds (spec.behavior.scaleDown.stabilizationWindowSeconds).
EOF
}
t_check(){
  eq "targets Deployment web" web kubectl -n t16 get hpa web-hpa -o 'jsonpath={.spec.scaleTargetRef.name}'
  eq "minReplicas=2" 2 kubectl -n t16 get hpa web-hpa -o 'jsonpath={.spec.minReplicas}'
  eq "maxReplicas=6" 6 kubectl -n t16 get hpa web-hpa -o 'jsonpath={.spec.maxReplicas}'
  eq "cpu target 60%" 60 kubectl -n t16 get hpa web-hpa -o 'jsonpath={.spec.metrics[0].resource.target.averageUtilization}'
  eq "scaleDown stabilization 60s" 60 kubectl -n t16 get hpa web-hpa -o 'jsonpath={.spec.behavior.scaleDown.stabilizationWindowSeconds}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata: {name: web-hpa, namespace: t16}
spec:
  scaleTargetRef: {apiVersion: apps/v1, kind: Deployment, name: web}
  minReplicas: 2
  maxReplicas: 6
  metrics:
  - type: Resource
    resource: {name: cpu, target: {type: Utilization, averageUtilization: 60}}
  behavior:
    scaleDown: {stabilizationWindowSeconds: 60}
Y
EOF
}
