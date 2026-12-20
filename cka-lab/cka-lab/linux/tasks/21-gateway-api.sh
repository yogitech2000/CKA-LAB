T_TITLE="Gateway API: Gateway + weighted HTTPRoute"; T_LEVEL=3; T_DOMAIN="Services & Networking"; T_PTS=7; T_NS=t21
t_setup(){ mkns t21
  for v in web-v1 web-v2; do kubectl -n t21 create deploy $v --image=nginx:1.27 >/dev/null; kubectl -n t21 expose deploy $v --port=80 >/dev/null; done; }
t_task(){ cat <<'EOF'
(Gateway API CRDs and GatewayClass `lab-gc` are installed; there is no data-plane controller, the grader checks the objects.)
Namespace t21 has services web-v1 and web-v2 (port 80).
1. Gateway `web-gw`: gatewayClassName lab-gc, one listener named http, port 80, protocol HTTP.
2. HTTPRoute `web-route`: parent web-gw, hostname gw.cka.local, path prefix / ,
   canary split: 80% of traffic to web-v1 and 20% to web-v2 (backendRefs weights).
EOF
}
t_check(){
  eq "gatewayClassName lab-gc" lab-gc kubectl -n t21 get gateway web-gw -o 'jsonpath={.spec.gatewayClassName}'
  eq "listener port 80" 80 kubectl -n t21 get gateway web-gw -o 'jsonpath={.spec.listeners[0].port}'
  eq "listener protocol HTTP" HTTP kubectl -n t21 get gateway web-gw -o 'jsonpath={.spec.listeners[0].protocol}'
  eq "route parent web-gw" web-gw kubectl -n t21 get httproute web-route -o 'jsonpath={.spec.parentRefs[0].name}'
  eq "hostname gw.cka.local" gw.cka.local kubectl -n t21 get httproute web-route -o 'jsonpath={.spec.hostnames[0]}'
  eq "web-v1 weight 80" 80 kubectl -n t21 get httproute web-route -o 'jsonpath={.spec.rules[0].backendRefs[?(@.name=="web-v1")].weight}'
  eq "web-v2 weight 20" 20 kubectl -n t21 get httproute web-route -o 'jsonpath={.spec.rules[0].backendRefs[?(@.name=="web-v2")].weight}'
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: web-gw, namespace: t21}
spec:
  gatewayClassName: lab-gc
  listeners: [{name: http, port: 80, protocol: HTTP}]
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: web-route, namespace: t21}
spec:
  parentRefs: [{name: web-gw}]
  hostnames: [gw.cka.local]
  rules:
  - matches: [{path: {type: PathPrefix, value: /}}]
    backendRefs:
    - {name: web-v1, port: 80, weight: 80}
    - {name: web-v2, port: 80, weight: 20}
Y
EOF
}
