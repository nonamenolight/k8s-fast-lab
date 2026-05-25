# K8s Fast Lab

这个目录是一套面向 DevOps 入门者的 Kubernetes 快速实战案例。你刚学完 Jenkins，可以按这里的顺序把 K8s 的核心概念串起来：从 Pod 到 Deployment、Service、配置、存储、健康检查、Ingress、RBAC，再到 Helm/Kustomize 和 CI/CD 发布。

## 你会学到什么

1. `Pod`：K8s 最小调度单元。
2. `Deployment`：声明式发布、滚动更新、回滚、副本管理。
3. `Service`：集群内服务发现、负载均衡、NodePort 暴露。
4. `ConfigMap` / `Secret`：配置和敏感信息管理。
5. `Volume` / `PVC`：数据持久化。
6. `Probe` / `HPA`：健康检查和弹性伸缩。
7. `Ingress`：HTTP 入口路由。
8. `RBAC`：账号、角色和权限控制。
9. `Kustomize`：环境差异管理。
10. `Jenkins -> K8s`：把 CI 产物部署到集群。

## 本机准备

当前机器已经有 `kubectl` 客户端，但还需要一个可用集群。推荐二选一：

```bash
# 方案 A：kind，适合本地快速实验
brew install kind
kind create cluster --name k8s-fast-lab

# 方案 B：minikube，适合想体验更多本地插件
brew install minikube
minikube start
```

检查集群：

```bash
kubectl cluster-info
kubectl get nodes
```

## 快速开始

先创建命名空间：

```bash
kubectl apply -f 00-setup/namespace.yaml
```

然后按章节执行：

```bash
kubectl apply -f 01-pod/
kubectl apply -f 02-deployment/
kubectl apply -f 03-service/
kubectl apply -f 04-config-secret/
kubectl apply -f 05-storage/
kubectl apply -f 06-health-autoscale/
kubectl apply -f 07-ingress/
kubectl apply -f 08-rbac/
```

清理全部资源：

```bash
kubectl delete namespace k8s-lab
```

## 建议学习节奏

每天 60 到 90 分钟，3 到 5 天可以过完重要概念。

| 天数 | 章节 | 目标 |
| --- | --- | --- |
| Day 1 | 00-03 | 理解 Pod、Deployment、Service，能发布一个服务 |
| Day 2 | 04-06 | 理解配置、密钥、存储、健康检查、伸缩 |
| Day 3 | 07-08 | 理解 Ingress 和 RBAC，知道服务如何对外暴露和授权 |
| Day 4 | 09-10 | 理解多环境部署和 Jenkins 集成 |
| Day 5 | 复盘 | 独立画出一次应用发布到 K8s 的流程 |

## 常用观察命令

```bash
kubectl get all -n k8s-lab
kubectl describe pod -n k8s-lab <pod-name>
kubectl logs -n k8s-lab <pod-name>
kubectl rollout status deployment/webapp -n k8s-lab
kubectl rollout history deployment/webapp -n k8s-lab
kubectl get events -n k8s-lab --sort-by=.lastTimestamp
```

## 和 Jenkins 的关系

Jenkins 通常负责：

1. 拉代码、跑测试。
2. 构建镜像并推送到镜像仓库。
3. 更新 K8s YAML 或 Helm values 里的镜像 tag。
4. 执行 `kubectl apply`、`helm upgrade` 或触发 GitOps 工具。

K8s 负责：

1. 拉取镜像。
2. 调度容器到节点。
3. 维持副本数量。
4. 处理服务发现、滚动更新、回滚、自愈和伸缩。

