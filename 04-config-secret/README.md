# 04 ConfigMap And Secret

`ConfigMap` 放普通配置，`Secret` 放敏感配置。生产里 Secret 还应结合外部密钥系统、加密和权限控制。

```bash
kubectl apply -f 04-config-secret/
kubectl get configmap,secret,pods -n k8s-lab
kubectl logs -n k8s-lab config-demo
```

观察点：

- 环境变量如何进入容器。
- Secret 默认只是 base64 编码，不等于强加密。
- 配置变更后，已运行 Pod 不一定自动重启。

