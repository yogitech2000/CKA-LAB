T_TITLE="ClusterIP and NodePort services"; T_LEVEL=1; T_DOMAIN="Services & Networking"; T_PTS=5; T_NS=t05
t_setup(){ mkns t05; kubectl -n t05 create deploy api --image=nginx:1.27 --replicas=2 >/dev/null; waitdep t05 api; }
t_task(){ cat <<'EOF'
Namespace t05 has Deployment `api` (2 replicas, pods labelled app=api).
1. Service `api-svc` (ClusterIP): port 8080 -> targetPort 80.
2. Service `api-np` (NodePort): port 80 -> targetPort 80, nodePort 30080.
3. Save the ClusterIP of api-svc to /opt/cka/05/clusterip.txt
Both services must have 2 endpoints.
EOF
}
t_check(){
  eq "api-svc port 8080" 8080 kubectl -n t05 get svc api-svc -o 'jsonpath={.spec.ports[0].port}'
  eq "api-svc targetPort 80" 80 kubectl -n t05 get svc api-svc -o 'jsonpath={.spec.ports[0].targetPort}'
  eq "api-np type NodePort" NodePort kubectl -n t05 get svc api-np -o 'jsonpath={.spec.type}'
  eq "api-np nodePort 30080" 30080 kubectl -n t05 get svc api-np -o 'jsonpath={.spec.ports[0].nodePort}'
  f(){ [[ $(kubectl -n t05 get endpoints api-svc -o 'jsonpath={.subsets[*].addresses[*].ip}' | wc -w) -eq 2 && $(kubectl -n t05 get endpoints api-np -o 'jsonpath={.subsets[*].addresses[*].ip}' | wc -w) -eq 2 ]]; }
  chk "both services have 2 endpoints" f
  g(){ [[ $(cat /opt/cka/05/clusterip.txt) == $(kubectl -n t05 get svc api-svc -o 'jsonpath={.spec.clusterIP}') ]]; }
  chk "clusterip.txt correct" g
}
t_solution(){ cat <<'EOF'
kubectl -n t05 expose deploy api --name=api-svc --port=8080 --target-port=80
kubectl -n t05 expose deploy api --name=api-np --type=NodePort --port=80 --target-port=80
kubectl -n t05 patch svc api-np -p '{"spec":{"ports":[{"port":80,"nodePort":30080}]}}'
kubectl -n t05 get svc api-svc -o jsonpath='{.spec.clusterIP}' > /opt/cka/05/clusterip.txt
EOF
}
