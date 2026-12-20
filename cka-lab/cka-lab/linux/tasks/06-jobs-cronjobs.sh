T_TITLE="Job and CronJob"; T_LEVEL=1; T_DOMAIN="Workloads"; T_PTS=4; T_NS=t06
t_setup(){ mkns t06; }
t_task(){ cat <<'EOF'
Namespace t06.
1. Job `backup`: image busybox:1.36, command `echo backing up`, completions=3, parallelism=2, backoffLimit=1.
2. CronJob `report`: schedule "*/5 * * * *", image busybox:1.36 running `date`,
   concurrencyPolicy=Forbid, successfulJobsHistoryLimit=2, failedJobsHistoryLimit=1.
EOF
}
t_check(){
  eq "job completions=3" 3 kubectl -n t06 get job backup -o 'jsonpath={.spec.completions}'
  eq "job parallelism=2" 2 kubectl -n t06 get job backup -o 'jsonpath={.spec.parallelism}'
  eq "job backoffLimit=1" 1 kubectl -n t06 get job backup -o 'jsonpath={.spec.backoffLimit}'
  eq "job finished 3 pods" 3 kubectl -n t06 get job backup -o 'jsonpath={.status.succeeded}'
  eq "cronjob schedule" '*/5 * * * *' kubectl -n t06 get cronjob report -o 'jsonpath={.spec.schedule}'
  eq "concurrencyPolicy=Forbid" Forbid kubectl -n t06 get cronjob report -o 'jsonpath={.spec.concurrencyPolicy}'
  eq "history limits 2/1" "2/1" bash -c "kubectl -n t06 get cronjob report -o 'jsonpath={.spec.successfulJobsHistoryLimit}/{.spec.failedJobsHistoryLimit}'"
}
t_solution(){ cat <<'EOF'
kubectl -n t06 create job backup --image=busybox:1.36 --dry-run=client -o yaml -- echo backing up > job.yaml
# add under spec:  completions: 3 / parallelism: 2 / backoffLimit: 1   then: kubectl apply -f job.yaml
kubectl -n t06 create cronjob report --image=busybox:1.36 --schedule="*/5 * * * *" --dry-run=client -o yaml -- date > cj.yaml
# add under spec: concurrencyPolicy: Forbid / successfulJobsHistoryLimit: 2 / failedJobsHistoryLimit: 1
kubectl apply -f cj.yaml
EOF
}
