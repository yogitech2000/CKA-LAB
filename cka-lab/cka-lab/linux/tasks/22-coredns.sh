T_TITLE="CoreDNS rewrite rule"; T_LEVEL=3; T_DOMAIN="Services & Networking"; T_PTS=7; T_NS=t22
t_setup(){ mkns t22; kubectl -n t22 create deploy api --image=nginx:1.27 >/dev/null; kubectl -n t22 expose deploy api --port=80 >/dev/null
  kubectl -n t22 run dnstest --image=busybox:1.28 -- sleep 3600 >/dev/null; waitpods t22; waitdep t22 api; }
t_clean(){ [[ -f $STATE/Corefile.orig ]] && { kubectl -n kube-system patch cm coredns --type merge -p "$(jq -n --rawfile c "$STATE/Corefile.orig" '{data:{Corefile:$c}}')"; kubectl -n kube-system rollout restart deploy coredns; }; true; }
t_task(){ cat <<'EOF'
Namespace t22 has Service `api` and a client pod `dnstest` (busybox:1.28, has nslookup).
1. Edit CoreDNS (ConfigMap `coredns` in kube-system) so that the name legacy.cka.local resolves to the Service
   api.t22.svc.cluster.local (use the CoreDNS `rewrite` plugin). Make sure CoreDNS picks the change up.
2. From the dnstest pod run nslookup for api.t22.svc.cluster.local and save the Service IP it prints to /opt/cka/22/ip.txt
EOF
}
t_check(){
  ip=$(kubectl -n t22 get svc api -o 'jsonpath={.spec.clusterIP}')
  f(){ kubectl -n t22 exec dnstest -- nslookup legacy.cka.local | sed -n '/^Name:/,$p' | grep -q "$ip"; }
  chk "legacy.cka.local resolves to the api Service IP" f
  eq "ip.txt has the Service IP" "$ip" cat /opt/cka/22/ip.txt
  has "Corefile uses rewrite" rewrite kubectl -n kube-system get cm coredns -o 'jsonpath={.data.Corefile}'
}
t_solution(){ cat <<'EOF'
kubectl -n kube-system edit cm coredns
#   add this line ABOVE the "kubernetes cluster.local ..." line inside .:53 { }
#       rewrite name legacy.cka.local api.t22.svc.cluster.local
kubectl -n kube-system rollout restart deploy coredns
kubectl -n t22 exec dnstest -- nslookup legacy.cka.local
kubectl -n t22 get svc api -o jsonpath='{.spec.clusterIP}' > /opt/cka/22/ip.txt
EOF
}
