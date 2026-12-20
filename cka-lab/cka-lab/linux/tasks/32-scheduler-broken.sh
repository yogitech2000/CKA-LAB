T_TITLE="Pods stay Pending: broken kube-scheduler"; T_LEVEL=4; T_DOMAIN="Troubleshooting"; T_PTS=8; T_DISRUPT=1; T_NS=t32
t_clean(){ nx $CP "sed -i 's#kube-schedulerr#kube-scheduler#' /etc/kubernetes/manifests/kube-scheduler.yaml" >/dev/null 2>&1; true; }
t_setup(){ mkns t32; nx $CP "sed -i 's#- kube-scheduler#- kube-schedulerr#' /etc/kubernetes/manifests/kube-scheduler.yaml"
  for i in {1..40}; do [[ $(kubectl -n kube-system get pod -l component=kube-scheduler -o 'jsonpath={.items[0].status.containerStatuses[0].ready}') != true ]] && break; sleep 3; done
  kubectl -n t32 run sched-test --image=nginx:1.27 >/dev/null; }
t_task(){ cat <<'EOF'
Pod `sched-test` in namespace t32 stays Pending and nothing else gets scheduled either.
Find the root cause (control plane!) and fix it so that sched-test starts Running.
EOF
}
t_check(){
  eq "kube-scheduler pod Running" Running kubectl -n kube-system get pod -l component=kube-scheduler -o 'jsonpath={.items[0].status.phase}'
  eq "sched-test Running" Running kubectl -n t32 get pod sched-test -o 'jsonpath={.status.phase}'
}
t_solution(){ cat <<'EOF'
kubectl -n t32 describe pod sched-test | tail -5                   # no events: nobody is scheduling
kubectl -n kube-system get pods | grep scheduler                   # Error / CrashLoopBackOff / RunContainerError
kubectl -n kube-system describe pod kube-scheduler-cka-control-plane | tail
cka ssh cp
  vim /etc/kubernetes/manifests/kube-scheduler.yaml                # command: "kube-schedulerr" typo -> kube-scheduler
  crictl ps | grep scheduler
EOF
}
