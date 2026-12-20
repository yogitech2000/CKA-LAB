T_TITLE="kubeadm: certs, join command, static pods"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=6; T_NS=
t_setup(){ nx $CP "rm -f /root/cert-expiry.txt /root/join-cmd.txt /root/static-pods.txt /root/kubeadm-version.txt"; }
t_task(){ cat <<'EOF'
Work on the control-plane node (`cka ssh cp`) and write these files THERE (in /root):
1. /root/cert-expiry.txt     output of the kubeadm command that checks certificate expiration
2. /root/join-cmd.txt        a fresh `kubeadm join ...` command for adding a new worker node
3. /root/static-pods.txt     file names of the control-plane static pod manifests (directory the kubelet watches)
4. /root/kubeadm-version.txt the kubeadm version in short form (e.g. v1.xx.y)
EOF
}
t_check(){
  chk "cert-expiry.txt lists apiserver cert" nx $CP "grep -q apiserver /root/cert-expiry.txt && grep -qi 'EXPIRES' /root/cert-expiry.txt"
  chk "join-cmd.txt has kubeadm join + token" nx $CP "grep -q 'kubeadm join' /root/join-cmd.txt && grep -q -- '--token' /root/join-cmd.txt"
  chk "static-pods.txt lists etcd + apiserver manifests" nx $CP "grep -q etcd.yaml /root/static-pods.txt && grep -q kube-apiserver.yaml /root/static-pods.txt"
  chk "kubeadm-version.txt looks like vX.Y.Z" nx $CP "grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+' /root/kubeadm-version.txt"
}
t_solution(){ cat <<'EOF'
cka ssh cp
  kubeadm certs check-expiration > /root/cert-expiry.txt
  kubeadm token create --print-join-command > /root/join-cmd.txt
  ls /etc/kubernetes/manifests > /root/static-pods.txt
  kubeadm version -o short > /root/kubeadm-version.txt
EOF
}
