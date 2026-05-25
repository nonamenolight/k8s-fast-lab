# 01 Pod

`Pod` 是 K8s 调度和运行容器的最小单位。实际生产里很少直接管理 Pod，通常由 `Deployment` 创建和替换 Pod。

```bash
kubectl apply -f 00-setup/namespace.yaml
kubectl apply -f 01-pod/pod.yaml
kubectl get pods -n k8s-lab -o wide
kubectl logs -n k8s-lab simple-nginx
kubectl describe pod -n k8s-lab simple-nginx
```

观察点：

- Pod 被调度到了哪个 Node。
- 容器镜像是什么。
- Pod IP 和 Node IP 的区别。
- 删除 Pod 后不会自动恢复，因为它不是 Deployment 管理的。

```bash
kubectl delete pod -n k8s-lab simple-nginx
```

