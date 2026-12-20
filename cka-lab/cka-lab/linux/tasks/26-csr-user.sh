T_TITLE="Certificate signing request for a new user"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=7; T_NS=t26
t_setup(){ mkns t26; openssl genrsa -out /opt/cka/26/jane.key 2048 2>/dev/null
  openssl req -new -key /opt/cka/26/jane.key -subj "/CN=jane/O=dev" -out /opt/cka/26/jane.csr; }
t_clean(){ kubectl delete csr jane --ignore-not-found >/dev/null 2>&1; true; }
t_task(){ cat <<'EOF'
A CSR for user `jane` exists at /opt/cka/26/jane.csr.
1. Create a CertificateSigningRequest `jane` from it: signerName kubernetes.io/kube-apiserver-client,
   usages: client auth, expirationSeconds 86400. Approve it.
2. Save the issued certificate (decoded PEM) to /opt/cka/26/jane.crt
3. In namespace t26 let user jane `get` and `list` pods (Role `pod-viewer`, RoleBinding `jane-view`) - nothing else.
EOF
}
t_check(){
  eq "CSR approved" Approved kubectl get csr jane -o 'jsonpath={.status.conditions[0].type}'
  eq "expirationSeconds 86400" 86400 kubectl get csr jane -o 'jsonpath={.spec.expirationSeconds}'
  f(){ openssl x509 -in /opt/cka/26/jane.crt -noout -subject | grep -q jane; }
  chk "jane.crt is a valid cert for jane" f
  eq "jane can list pods in t26" yes kubectl auth can-i list pods -n t26 --as jane
  eq "jane cannot delete pods" no kubectl auth can-i delete pods -n t26 --as jane
}
t_solution(){ cat <<'EOF'
cat <<Y | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata: {name: jane}
spec:
  request: $(base64 -w0 < /opt/cka/26/jane.csr)
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 86400
  usages: [client auth]
Y
kubectl certificate approve jane
kubectl get csr jane -o jsonpath='{.status.certificate}' | base64 -d > /opt/cka/26/jane.crt
kubectl -n t26 create role pod-viewer --verb=get,list --resource=pods
kubectl -n t26 create rolebinding jane-view --role=pod-viewer --user=jane
EOF
}
