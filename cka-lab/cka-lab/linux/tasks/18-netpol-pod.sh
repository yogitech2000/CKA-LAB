T_TITLE="NetworkPolicy: allow only backend -> db"; T_LEVEL=3; T_DOMAIN="Services & Networking"; T_PTS=6; T_NS=t18
t_setup(){ mkns t18
  kubectl -n t18 run db --image=nginx:1.27 --labels=app=db --port=80 >/dev/null; kubectl -n t18 expose pod db --port=80 >/dev/null
  kubectl -n t18 run backend --image=busybox:1.36 --labels=tier=backend -- sleep 3600 >/dev/null
  kubectl -n t18 run frontend --image=busybox:1.36 --labels=tier=frontend -- sleep 3600 >/dev/null; waitpods t18; }
t_task(){ cat <<'EOF'
Namespace t18 has pods db (app=db, service `db`:80), backend (tier=backend) and frontend (tier=frontend).
Create NetworkPolicy `db-allow-backend` in t18 so that pods labelled app=db accept ingress ONLY from pods
labelled tier=backend, on TCP port 80. frontend must no longer reach db; backend still must.
(Tip: test with  kubectl -n t18 exec backend -- wget -qO- -T 3 http://db )
EOF
}
t_check(){
  reach(){ kubectl -n t18 exec "$1" -- wget -qO- -T 3 http://db; }
  chk "backend can reach db" reach backend
  f(){ ! reach frontend; }
  chk "frontend is blocked" f
  eq "policy selects app=db" db kubectl -n t18 get netpol db-allow-backend -o 'jsonpath={.spec.podSelector.matchLabels.app}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: db-allow-backend, namespace: t18}
spec:
  podSelector: {matchLabels: {app: db}}
  policyTypes: [Ingress]
  ingress:
  - from: [{podSelector: {matchLabels: {tier: backend}}}]
    ports: [{protocol: TCP, port: 80}]
Y
EOF
}
