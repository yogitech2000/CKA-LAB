T_TITLE="Ingress with host and two paths"; T_LEVEL=3; T_DOMAIN="Services & Networking"; T_PTS=5; T_NS=t20
t_setup(){ mkns t20
  kubectl apply -f - >/dev/null <<'Y'
apiVersion: networking.k8s.io/v1
kind: IngressClass
metadata: {name: nginx}
spec: {controller: k8s.io/ingress-nginx}
Y
  for a in app1 app2; do kubectl -n t20 create deploy $a --image=nginx:1.27 >/dev/null; kubectl -n t20 expose deploy $a --port=80 >/dev/null; done; }
t_clean(){ kubectl delete ingressclass nginx --ignore-not-found >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
(This lab cluster has no ingress controller - the grader checks the Ingress object, like the first half of a real task.)
Namespace t20 has services app1 and app2 (port 80). Create Ingress `site`:
 - ingressClassName nginx, host cka.local
 - path /app1 (pathType Prefix) -> service app1:80
 - path /app2 (pathType Prefix) -> service app2:80
 - annotation nginx.ingress.kubernetes.io/rewrite-target: /
EOF
}
t_check(){
  eq "ingressClassName nginx" nginx kubectl -n t20 get ing site -o 'jsonpath={.spec.ingressClassName}'
  eq "host cka.local" cka.local kubectl -n t20 get ing site -o 'jsonpath={.spec.rules[0].host}'
  eq "/app1 -> app1" app1 kubectl -n t20 get ing site -o 'jsonpath={.spec.rules[0].http.paths[?(@.path=="/app1")].backend.service.name}'
  eq "/app2 -> app2" app2 kubectl -n t20 get ing site -o 'jsonpath={.spec.rules[0].http.paths[?(@.path=="/app2")].backend.service.name}'
  eq "pathType Prefix" Prefix kubectl -n t20 get ing site -o 'jsonpath={.spec.rules[0].http.paths[0].pathType}'
  eq "rewrite-target annotation" / kubectl -n t20 get ing site -o 'jsonpath={.metadata.annotations.nginx\.ingress\.kubernetes\.io/rewrite-target}'
}
t_solution(){ cat <<'EOF'
kubectl -n t20 create ingress site --class=nginx --rule="cka.local/app1*=app1:80" --rule="cka.local/app2*=app2:80" \
  --annotation nginx.ingress.kubernetes.io/rewrite-target=/
# (the trailing * makes pathType Prefix)
EOF
}
