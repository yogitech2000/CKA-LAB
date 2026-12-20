T_TITLE="Kustomize overlay"; T_LEVEL=3; T_DOMAIN="Cluster Architecture"; T_PTS=6; T_NS=t24
t_setup(){ mkns t24; local d=/opt/cka/24; mkdir -p $d/base $d/overlays/prod
  cat > $d/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: web}
spec:
  replicas: 1
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec: {containers: [{name: nginx, image: "nginx:1.25"}]}
Y
  cat > $d/base/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata: {name: web}
spec: {selector: {app: web}, ports: [{port: 80}]}
Y
  printf 'resources:\n- deployment.yaml\n- service.yaml\n' > $d/base/kustomization.yaml
  printf 'resources:\n- ../../base\n' > $d/overlays/prod/kustomization.yaml; }
t_task(){ cat <<'EOF'
Base manifests are in /opt/cka/24/base. Edit /opt/cka/24/overlays/prod/kustomization.yaml so that it
 - deploys into namespace t24, with namePrefix `prod-`
 - adds label env=prod to all resources
 - sets replicas of Deployment web to 3 and the image to nginx:1.27
Then apply it with kubectl (the Deployment must be `prod-web`, Service `prod-web`).
EOF
}
t_check(){
  eq "deployment prod-web replicas 3" 3 kubectl -n t24 get deploy prod-web -o 'jsonpath={.spec.replicas}'
  eq "image nginx:1.27" nginx:1.27 kubectl -n t24 get deploy prod-web -o 'jsonpath={.spec.template.spec.containers[0].image}'
  eq "label env=prod" prod kubectl -n t24 get deploy prod-web -o 'jsonpath={.metadata.labels.env}'
  chk "service prod-web exists" kubectl -n t24 get svc prod-web
  eq "deployment available" 3 kubectl -n t24 get deploy prod-web -o 'jsonpath={.status.availableReplicas}'
}
t_solution(){ cat <<'EOF'
cat > /opt/cka/24/overlays/prod/kustomization.yaml <<Y
resources:
- ../../base
namespace: t24
namePrefix: prod-
labels:
- pairs: {env: prod}
  includeSelectors: true
replicas:
- {name: web, count: 3}
images:
- {name: nginx, newTag: "1.27"}
Y
kubectl kustomize /opt/cka/24/overlays/prod | less     # preview
kubectl apply -k /opt/cka/24/overlays/prod
EOF
}
