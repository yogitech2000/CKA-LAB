T_TITLE="Static pod on a worker node"; T_LEVEL=2; T_DOMAIN="Cluster Architecture"; T_PTS=5; T_NS=t11
t_setup(){ mkns t11; }
t_clean(){ nx $W1 "rm -f /etc/kubernetes/manifests/static-web*.yaml" >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
(use `cka ssh w1` to get onto node cka-worker, like `ssh` in the exam)
1. Find the staticPodPath configured for the kubelet on cka-worker and save that path on THIS machine to /opt/cka/11/path.txt
2. Create a static pod named `static-web` (image nginx:1.27) in namespace t11 on node cka-worker.
   It must appear in the API as the mirror pod `static-web-cka-worker` and be Running.
EOF
}
t_check(){
  eq "path.txt = staticPodPath" /etc/kubernetes/manifests cat /opt/cka/11/path.txt
  eq "mirror pod static-web-cka-worker Running" Running kubectl -n t11 get pod static-web-cka-worker -o 'jsonpath={.status.phase}'
  eq "pod is owned by the Node (static)" Node kubectl -n t11 get pod static-web-cka-worker -o 'jsonpath={.metadata.ownerReferences[0].kind}'
}
t_solution(){ cat <<'EOF'
cka ssh w1
  grep staticPodPath /var/lib/kubelet/config.yaml            # -> /etc/kubernetes/manifests
  cat > /etc/kubernetes/manifests/static-web.yaml <<Y
apiVersion: v1
kind: Pod
metadata: {name: static-web, namespace: t11}
spec:
  containers: [{name: web, image: nginx:1.27}]
Y
  exit
echo /etc/kubernetes/manifests > /opt/cka/11/path.txt
EOF
}
