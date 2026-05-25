# Day 5: 综合复盘和排障清单

Day 5 不急着学新对象，而是把前几天串成一条完整 DevOps 发布链路。

## 你现在应该能画出的链路

```text
Developer
  |
  v
Git Repository
  |
  v
Jenkins Pipeline
  |
  | build image
  | push image
  | kubectl apply / set image
  v
Kubernetes API Server
  |
  v
Deployment -> ReplicaSet -> Pod -> Container
     |
     v
Service -> Ingress -> User
```

## 综合演练：从零发布一个服务

如果你想完全从头来一遍：

```bash
kubectl delete namespace k8s-lab --ignore-not-found
kubectl apply -f 00-setup/namespace.yaml
```

创建应用：

```bash
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl rollout status deployment/webapp -n k8s-lab
```

验证内部状态：

```bash
kubectl get deploy,rs,pods,svc,endpoints -n k8s-lab -o wide
```

本机访问：

```bash
kubectl port-forward -n k8s-lab service/webapp 8080:80
curl -I http://127.0.0.1:8080
```

## 综合演练：配置和存储

```bash
kubectl apply -f 04-config-secret/
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/config-demo -n k8s-lab --timeout=60s
kubectl logs -n k8s-lab config-demo
```

```bash
kubectl apply -f 05-storage/
kubectl wait --for=condition=Ready pod/storage-demo -n k8s-lab --timeout=120s
kubectl exec -n k8s-lab storage-demo -- sh -c 'date >> /data/log.txt && cat /data/log.txt'
```

## 综合演练：发布新版本

构建本地镜像：

```bash
docker build -t k8s-fast-lab-webapp:dev apps/webapp
docker save k8s-fast-lab-webapp:dev | docker exec -i k8s-fast-lab-control-plane ctr --namespace=k8s.io images import -
```

发布：

```bash
./10-cicd/deploy.sh k8s-fast-lab-webapp:dev
```

检查：

```bash
kubectl rollout history deployment/webapp -n k8s-lab
kubectl get pods -n k8s-lab -l app=webapp -o wide
```

## 排障入口：先看什么

### 1. Pod 没起来

```bash
kubectl get pods -n k8s-lab
kubectl describe pod -n k8s-lab <pod-name>
kubectl logs -n k8s-lab <pod-name>
```

重点看 `describe` 最后的 `Events`。

常见原因：

- `ErrImagePull`: 镜像名、tag、网络、镜像仓库凭证问题
- `ImagePullBackOff`: 拉镜像失败后的退避重试
- `CrashLoopBackOff`: 容器启动后反复退出
- `Pending`: 调度失败、资源不足、PVC 未绑定
- `CreateContainerConfigError`: ConfigMap、Secret、挂载配置错误

### 2. Deployment 发布卡住

```bash
kubectl rollout status deployment/webapp -n k8s-lab
kubectl describe deployment webapp -n k8s-lab
kubectl get rs,pods -n k8s-lab
```

常见原因：

- 新 Pod 镜像拉取失败
- readinessProbe 一直失败
- 资源 request 太高，无法调度
- Deployment selector 和 Pod label 不匹配

### 3. Service 访问不到

```bash
kubectl get svc,endpoints -n k8s-lab webapp
kubectl get pods -n k8s-lab --show-labels
```

重点检查：

- Service selector 是否匹配 Pod labels
- Endpoints 是否为空
- Service port 和 targetPort 是否正确

如果 endpoints 为空，通常不是网络问题，而是 selector 没选中 Pod 或 Pod 没 Ready。

### 4. Ingress 访问不到

```bash
kubectl get ingress -n k8s-lab
kubectl describe ingress webapp -n k8s-lab
kubectl get pods,svc -n ingress-nginx
```

本地验证：

```bash
kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 18080:80
curl -I -H 'Host: webapp.local' http://127.0.0.1:18080/
```

重点检查：

- Ingress Controller 是否 Ready
- `ingressClassName` 是否正确
- Host 头是否匹配
- 后端 Service 是否存在

### 5. HPA 显示 unknown

```bash
kubectl get hpa -n k8s-lab
kubectl top pods -n k8s-lab
kubectl get pods -n kube-system | grep metrics
```

常见原因：

- metrics-server 没安装
- metrics-server 没 Ready
- Deployment 没写 CPU request

## 高频命令清单

```bash
kubectl get all -n k8s-lab
kubectl get events -n k8s-lab --sort-by=.lastTimestamp
kubectl describe pod -n k8s-lab <pod-name>
kubectl logs -n k8s-lab <pod-name>
kubectl exec -n k8s-lab -it <pod-name> -- sh
kubectl rollout status deployment/webapp -n k8s-lab
kubectl rollout history deployment/webapp -n k8s-lab
kubectl rollout undo deployment/webapp -n k8s-lab
kubectl auth can-i get pods --as=system:serviceaccount:k8s-lab:pod-reader -n k8s-lab
```

## 最终复盘问题

请你不用看文档，自己解释：

1. Jenkins 构建出镜像后，K8s 如何使用这个镜像？
2. Deployment 为什么能滚动更新？
3. Service 为什么不能替代 Ingress？
4. ConfigMap 改了以后，已经运行的 Pod 会自动感知吗？
5. PVC 删除和 Pod 删除有什么不同？
6. RBAC 为什么应该按 namespace 和最小权限设计？
7. 你排查一个失败 Pod 的前三个命令是什么？

## 建议下一步

完成这 5 天后，可以继续学：

- Helm：应用打包和 values 管理
- StatefulSet：有状态服务
- DaemonSet：每个节点运行一个 Pod
- NetworkPolicy：网络访问控制
- GitOps：Argo CD 或 Flux
- Prometheus + Grafana：监控体系
- EFK / Loki：日志体系

