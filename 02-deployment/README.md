# 02 Deployment

`Deployment` 用来声明应用应该有多少副本、用哪个镜像、如何滚动更新。它通过 `ReplicaSet` 间接管理 Pod。

```bash
kubectl apply -f 02-deployment/deployment.yaml
kubectl get deploy,rs,pods -n k8s-lab
kubectl rollout status deployment/webapp -n k8s-lab
```

体验自愈：

```bash
kubectl delete pod -n k8s-lab -l app=webapp
kubectl get pods -n k8s-lab -w
```

体验滚动更新：

```bash
kubectl set image deployment/webapp web=nginx:1.26-alpine -n k8s-lab
kubectl rollout status deployment/webapp -n k8s-lab
kubectl rollout history deployment/webapp -n k8s-lab
kubectl rollout undo deployment/webapp -n k8s-lab
```

