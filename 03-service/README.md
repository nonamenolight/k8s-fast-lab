# 03 Service

Pod IP 会变化，`Service` 给一组 Pod 提供稳定访问入口。

```bash
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl get svc,endpoints -n k8s-lab
```

集群内访问：

```bash
kubectl run curl -n k8s-lab --rm -it --image=curlimages/curl -- sh
curl http://webapp
```

本机临时访问：

```bash
kubectl port-forward -n k8s-lab service/webapp 8080:80
```

然后打开：

```bash
curl http://localhost:8080
```

