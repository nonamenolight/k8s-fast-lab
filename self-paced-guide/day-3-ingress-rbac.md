# Day 3: Ingress、RBAC 慢速自学手册

Day 3 解决两个生产中很关键的问题：HTTP 流量如何进入集群，以及账号权限如何控制。

## 今日目标

完成后你应该能回答：

1. `Service` 和 `Ingress` 分别解决什么问题？
2. 为什么 Ingress 需要 Ingress Controller？
3. `host`、`path`、`backend service` 是什么关系？
4. RBAC 中 `Role`、`RoleBinding`、`ServiceAccount` 分别是什么？
5. 什么是最小权限原则？

## 前置检查

确保 Day 1 的 webapp 存在：

```bash
cd /Users/zhiningwu/workspace/projects/k8s/k8s-fast-lab
kubectl apply -f 00-setup/namespace.yaml
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl rollout status deployment/webapp -n k8s-lab
kubectl get svc webapp -n k8s-lab
```

## 第 1 步：理解 Ingress 之前，先复习 Service

查看 Service：

```bash
kubectl get svc,endpoints -n k8s-lab webapp -o wide
```

意义：

`Service` 提供集群内部稳定入口。它能把请求转发到后端 Pod，但 `ClusterIP` 默认只在集群内部可访问。

如果你只是本地调试，可以用：

```bash
kubectl port-forward -n k8s-lab service/webapp 8080:80
curl -I http://127.0.0.1:8080
```

生产 HTTP 入口通常不会靠 port-forward，而是使用 Ingress 或网关。

## 第 2 步：安装 Ingress Controller

Ingress 只是“路由规则”。真正接收流量、解析规则、转发请求的是 Ingress Controller。

当前环境我已经安装过 ingress-nginx。你如果重建了集群，可以执行：

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
kubectl wait --namespace ingress-nginx --for=condition=Ready pod --selector=app.kubernetes.io/component=controller --timeout=180s
```

检查：

```bash
kubectl get pods,svc -n ingress-nginx
kubectl get ingressclass
```

意义：

`IngressClass` 告诉 K8s 某个 Ingress 应该由哪个控制器处理。我们案例中使用 `nginx`。

## 第 3 步：创建 Ingress 规则

先看文件：

```bash
cat 07-ingress/ingress.yaml
```

关键字段：

- `ingressClassName: nginx`
- `host: webapp.local`
- `path: /`
- `backend.service.name: webapp`
- `backend.service.port.number: 80`

创建：

```bash
kubectl apply -f 07-ingress/ingress.yaml
kubectl get ingress -n k8s-lab
```

意义：

这条规则表达的是：

访问 `webapp.local/` 的 HTTP 请求，转发到 `k8s-lab` namespace 里的 `webapp` Service 的 80 端口。

## 第 4 步：验证 Ingress 路由

这个 kind 集群创建时没有把容器内的 80/443 映射到宿主机，所以我们用 port-forward 验证 Ingress Controller：

```bash
kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 18080:80
```

保持这个命令运行，另开一个终端：

```bash
curl -I -H 'Host: webapp.local' http://127.0.0.1:18080/
```

如果看到：

```text
HTTP/1.1 200 OK
```

说明请求路径是通的：

```text
curl -> ingress-nginx-controller -> Ingress rule -> Service/webapp -> Pod
```

回到 port-forward 终端，按 `Ctrl+C` 停止。

不要急着继续，确认你理解：

- `Host` 头为什么必须是 `webapp.local`
- Ingress 后端为什么写 Service，而不是 Pod IP
- Service 后端 Pod 改变时，Ingress 规则为什么不用改

## 第 5 步：理解 RBAC

RBAC 是基于角色的访问控制。先看文件：

```bash
cat 08-rbac/rbac.yaml
```

里面有三个资源：

- `ServiceAccount`: 一个给程序使用的账号
- `Role`: 在某个 namespace 内允许做什么
- `RoleBinding`: 把 Role 绑定给某个账号

创建：

```bash
kubectl apply -f 08-rbac/
```

## 第 6 步：验证权限

这个账号被允许读取 Pod：

```bash
kubectl auth can-i get pods --as=system:serviceaccount:k8s-lab:pod-reader -n k8s-lab
```

预期：

```text
yes
```

这个账号不允许删除 Pod：

```bash
kubectl auth can-i delete pods --as=system:serviceaccount:k8s-lab:pod-reader -n k8s-lab
```

预期：

```text
no
```

意义：

这就是最小权限原则：只给它完成任务所需的权限。能读 Pod，不代表能删 Pod；能操作 `k8s-lab`，不代表能操作所有 namespace。

## 今日复盘问题

1. 为什么 Ingress 不能单独工作，必须有 Ingress Controller？
2. Ingress 规则为什么指向 Service？
3. `webapp.local` 是在哪里匹配的？
4. Role 和 ClusterRole 有什么直觉区别？
5. RoleBinding 的作用是什么？
6. 为什么 Jenkins 部署账号不应该直接给 cluster-admin？

## 清理本日资源

只清理案例规则和 RBAC：

```bash
kubectl delete -f 07-ingress/ --ignore-not-found
kubectl delete -f 08-rbac/ --ignore-not-found
```

如果你想清理 ingress-nginx controller：

```bash
kubectl delete namespace ingress-nginx
```

