# 06 Health And Autoscale

`readinessProbe` 决定 Pod 是否接收流量，`livenessProbe` 决定容器是否需要重启。`HPA` 根据指标自动调整副本数。

```bash
kubectl apply -f 06-health-autoscale/deployment.yaml
kubectl apply -f 06-health-autoscale/service.yaml
kubectl get pods -n k8s-lab
kubectl describe pod -n k8s-lab -l app=health-web
```

HPA 需要 metrics-server：

```bash
kubectl apply -f 06-health-autoscale/hpa.yaml
kubectl get hpa -n k8s-lab
```

如果 `TARGETS` 显示 `<unknown>`，说明集群没有安装 metrics-server。minikube 可以执行：

```bash
minikube addons enable metrics-server
```

