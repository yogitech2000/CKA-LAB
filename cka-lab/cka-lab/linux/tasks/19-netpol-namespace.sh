T_TITLE="NetworkPolicy: default deny + namespace allow"; T_LEVEL=3; T_DOMAIN="Services & Networking"; T_PTS=7; T_NS="t19 t19-trusted t19-other"
t_setup(){ mkns t19 t19-trusted t19-other
  kubectl label ns t19-trusted env=trusted --overwrite >/dev/null; kubectl label ns t19-other env=other --overwrite >/dev/null
  kubectl -n t19 run web --image=nginx:1.27 --port=80 >/dev/null; kubectl -n t19 expose pod web --port=80 >/dev/null
  kubectl -n t19-trusted run client --image=busybox:1.36 -- sleep 3600 >/dev/null
  kubectl -n t19-other run client --image=busybox:1.36 -- sleep 3600 >/dev/null
  for n in t19 t19-trusted t19-other; do waitpods $n; done; }
t_task(){ cat <<'EOF'
Namespace t19 runs pod/service `web` (port 80). Namespaces t19-trusted (label env=trusted) and t19-other (label env=other)
each run a pod `client`.
1. In t19 create NetworkPolicy `default-deny-ingress` that denies ALL ingress to every pod in the namespace.
2. In t19 create NetworkPolicy `allow-trusted` that allows ingress to all pods in t19, TCP 80, ONLY from
   namespaces labelled env=trusted.
EOF
}
t_check(){
  reach(){ kubectl -n "$1" exec client -- wget -qO- -T 3 http://web.t19; }
  chk "trusted namespace can reach web" reach t19-trusted
  f(){ ! reach t19-other; }
  chk "other namespace is blocked" f
  eq "default-deny covers all pods" "{}" kubectl -n t19 get netpol default-deny-ingress -o 'jsonpath={.spec.podSelector}'
  eq "default-deny type Ingress" Ingress kubectl -n t19 get netpol default-deny-ingress -o 'jsonpath={.spec.policyTypes[0]}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny-ingress, namespace: t19}
spec: {podSelector: {}, policyTypes: [Ingress]}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-trusted, namespace: t19}
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
  - from: [{namespaceSelector: {matchLabels: {env: trusted}}}]
    ports: [{protocol: TCP, port: 80}]
Y
EOF
}
