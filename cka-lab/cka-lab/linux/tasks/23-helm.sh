T_TITLE="Helm install, upgrade, rollback, template"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=7; T_NS=t23
t_setup(){ mkns t23; helm create /opt/cka/23/webapp >/dev/null; }
t_clean(){ helm uninstall web -n t23 >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
A Helm chart lives in /opt/cka/23/webapp. Use namespace t23.
1. Install it as release `web` with  replicaCount=3  and  image.tag=1.27
2. Upgrade the release to replicaCount=5
3. Roll the release back to revision 1 (final state: 3 replicas, release has 3 revisions in history)
4. Render the chart with `helm template` using release name `preview` -> /opt/cka/23/rendered.yaml
EOF
}
t_check(){
  eq "release web deployed" deployed bash -c "helm status web -n t23 -o json | jq -r .info.status"
  eq "history has 3 revisions" 3 bash -c "helm history web -n t23 -o json | jq length"
  eq "deployment replicas = 3" 3 kubectl -n t23 get deploy web-webapp -o 'jsonpath={.spec.replicas}'
  eq "image nginx:1.27" nginx:1.27 kubectl -n t23 get deploy web-webapp -o 'jsonpath={.spec.template.spec.containers[0].image}'
  chk "rendered.yaml rendered for 'preview'" grep -q preview-webapp /opt/cka/23/rendered.yaml
}
t_solution(){ cat <<'EOF'
cd /opt/cka/23
helm install web ./webapp -n t23 --set replicaCount=3 --set image.tag=1.27
helm upgrade web ./webapp -n t23 --set replicaCount=5 --set image.tag=1.27
helm history web -n t23
helm rollback web 1 -n t23
helm template preview ./webapp > rendered.yaml
EOF
}
