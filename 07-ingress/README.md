# 07 Ingress

`Ingress` 把 HTTP/HTTPS 流量按域名或路径转发到 Service。它需要 Ingress Controller，例如 nginx-ingress。

kind 示例：

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
```

minikube 示例：

```bash
minikube addons enable ingress
```

部署案例：

```bash
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl apply -f 07-ingress/ingress.yaml
kubectl get ingress -n k8s-lab
```

本地测试可以把域名解析到本地集群入口 IP，例如：

```bash
curl -H 'Host: webapp.local' http://127.0.0.1/
```

