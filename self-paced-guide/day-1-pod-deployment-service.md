# Day 1: Pod、Deployment、Service 慢速自学手册

本手册适合你自己重新做一遍。不要急着复制所有命令一次跑完。K8s 学习的重点不是“命令执行成功”，而是理解每个对象解决了什么问题。

## 今日目标

完成后你应该能回答：

1. `Namespace` 是什么，为什么要先建它？
2. `Pod` 是什么，为什么生产中很少直接管理 Pod？
3. `Deployment` 为什么能让 Pod 自动恢复？
4. `Service` 为什么能解决 Pod IP 变化的问题？
5. 遇到 `ErrImagePull`、`Pending`、`CrashLoopBackOff` 时应该先看哪里？

## 前置检查

进入案例目录：

```bash
cd /Users/zhiningwu/workspace/projects/k8s/k8s-fast-lab
```

确认当前 Kubernetes context：

```bash
kubectl config current-context
```

你应该看到：

```text
kind-k8s-fast-lab
```

如果不是，切换：

```bash
kubectl config use-context kind-k8s-fast-lab
```

确认节点 Ready：

```bash
kubectl get nodes -o wide
```

重点看：

- `STATUS` 应该是 `Ready`
- `ROLES` 通常是 `control-plane`
- `VERSION` 是当前集群版本

意义：

`Node` 是真正运行容器的机器。现在我们用的是 kind，所以这个 Node 实际上是一个 Docker 容器。

## 第 1 步：创建 Namespace

先看文件：

```bash
cat 00-setup/namespace.yaml
```

执行：

```bash
kubectl apply -f 00-setup/namespace.yaml
```

检查：

```bash
kubectl get namespace k8s-lab
```

意义：

`Namespace` 是 K8s 里的逻辑隔离空间。我们把学习资源都放到 `k8s-lab`，后面清理时只需要：

```bash
kubectl delete namespace k8s-lab
```

不要急着继续，确认你理解：

- 资源默认会创建到 `default` namespace
- 加 `metadata.namespace: k8s-lab` 后，资源会进入 `k8s-lab`
- `kubectl get pods` 默认只看 `default`
- `kubectl get pods -n k8s-lab` 才看我们的学习空间

## 第 2 步：创建第一个 Pod

先看文件：

```bash
cat 01-pod/pod.yaml
```

你会看到：

```yaml
kind: Pod
```

关键字段：

- `metadata.name`: Pod 名字
- `metadata.namespace`: 放在哪个 Namespace
- `spec.containers`: Pod 里运行哪些容器
- `image`: 容器镜像
- `containerPort`: 容器监听端口，只是说明信息，不等于对外暴露

创建 Pod：

```bash
kubectl apply -f 01-pod/pod.yaml
```

观察状态：

```bash
kubectl get pods -n k8s-lab -o wide
```

如果看到 `Running`，说明容器已启动。

如果看到 `ErrImagePull` 或 `ImagePullBackOff`，说明节点拉镜像失败。先看详情：

```bash
kubectl describe pod -n k8s-lab simple-nginx
```

重点看最后的 `Events`。生产排障时，这里非常重要。

如果是 Docker Hub 网络问题，可以手动拉取并导入 kind：

```bash
docker pull nginx:1.27-alpine
docker save nginx:1.27-alpine | docker exec -i k8s-fast-lab-control-plane ctr --namespace=k8s.io images import -
kubectl delete pod -n k8s-lab simple-nginx
kubectl apply -f 01-pod/pod.yaml
```

再等它 Ready：

```bash
kubectl wait --for=condition=Ready pod/simple-nginx -n k8s-lab --timeout=60s
```

看日志：

```bash
kubectl logs -n k8s-lab simple-nginx
```

意义：

`Pod` 是 K8s 最小运行单元。一个 Pod 里可以有一个或多个容器，这些容器共享网络和部分存储。多数业务场景下，一个 Pod 放一个主业务容器。

不要急着继续，确认你能解释：

- Pod 被调度到了哪个 Node？
- Pod IP 是多少？
- 容器镜像是什么？
- 日志来自哪个容器？

## 第 3 步：删除裸 Pod，观察不会自动恢复

删除：

```bash
kubectl delete pod -n k8s-lab simple-nginx
```

检查：

```bash
kubectl get pods -n k8s-lab
```

你应该看到：

```text
No resources found in k8s-lab namespace.
```

意义：

裸 Pod 没有控制器管理。你删除它，K8s 不会自动创建新的。这就是为什么生产环境通常不用裸 Pod 部署应用。

这里的关键结论：

`Pod` 负责运行容器，但不负责“长期保持几个副本一直存在”。

## 第 4 步：创建 Deployment

先看文件：

```bash
cat 02-deployment/deployment.yaml
```

重点字段：

- `kind: Deployment`
- `spec.replicas: 3`
- `spec.selector.matchLabels.app: webapp`
- `spec.template.metadata.labels.app: webapp`
- `spec.template.spec.containers`

注意：

`selector.matchLabels` 必须能匹配 `template.metadata.labels`，否则 Deployment 不知道自己要管理哪些 Pod。

创建：

```bash
kubectl apply -f 02-deployment/deployment.yaml
```

等待发布完成：

```bash
kubectl rollout status deployment/webapp -n k8s-lab
```

观察三层关系：

```bash
kubectl get deploy,rs,pods -n k8s-lab -o wide
```

你应该看到：

- 1 个 Deployment
- 1 个 ReplicaSet
- 3 个 Pod

意义：

`Deployment` 声明“我想要 3 个 webapp 副本”。K8s 控制器会不断检查实际状态。如果实际只有 2 个，它会补 1 个；如果实际有 4 个，它会删 1 个。

这是 K8s 的核心思想：

声明期望状态，然后由控制器持续修正实际状态。

## 第 5 步：演示 Deployment 自愈

先看当前 Pod：

```bash
kubectl get pods -n k8s-lab -l app=webapp
```

删除一个 Pod。把 `<pod-name>` 换成真实名字：

```bash
kubectl delete pod -n k8s-lab <pod-name>
```

马上观察：

```bash
kubectl get pods -n k8s-lab -l app=webapp -w
```

看到新 Pod 出现后，按 `Ctrl+C` 退出 watch。

意义：

你删除的是 Pod，但 Deployment 期望副本数仍然是 3。所以 ReplicaSet 会立刻创建新的 Pod。

不要急着继续，确认你发现了：

- 新 Pod 名字变了
- 新 Pod IP 可能变了
- Deployment 仍然保持 3 个副本

这说明：Pod 是临时的，不应该把 Pod 名字和 Pod IP 当成稳定入口。

## 第 6 步：创建 Service

先看文件：

```bash
cat 03-service/service.yaml
```

关键字段：

- `kind: Service`
- `spec.type: ClusterIP`
- `spec.selector.app: webapp`
- `port: 80`
- `targetPort: 80`

创建：

```bash
kubectl apply -f 03-service/service.yaml
```

观察：

```bash
kubectl get svc -n k8s-lab
kubectl get endpoints -n k8s-lab webapp
```

你会看到：

- Service 有一个稳定的 `CLUSTER-IP`
- Endpoints 指向 3 个 Pod IP

意义：

`Service` 用 label selector 找到一组 Pod，并给它们提供一个稳定访问入口。

Pod 可以删掉重建，IP 可以变化，但 Service 的名字和 ClusterIP 保持稳定。

## 第 7 步：从本机访问 Service

`ClusterIP` 默认只能在集群内部访问。为了从本机测试，用端口转发：

```bash
kubectl port-forward -n k8s-lab service/webapp 8080:80
```

这个命令会占住当前终端。保持它运行，另开一个终端执行：

```bash
curl -I http://127.0.0.1:8080
```

如果看到：

```text
HTTP/1.1 200 OK
```

说明访问成功。

测试完回到 port-forward 终端，按 `Ctrl+C` 停止。

意义：

`port-forward` 适合本地调试，不是生产暴露方式。生产里通常用：

- `Ingress`
- `LoadBalancer`
- API Gateway
- Service Mesh Gateway

## 第 8 步：滚动更新和回滚

查看当前镜像：

```bash
kubectl get deployment webapp -n k8s-lab -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

更新镜像：

```bash
kubectl set image deployment/webapp web=nginx:1.26-alpine -n k8s-lab
```

观察发布：

```bash
kubectl rollout status deployment/webapp -n k8s-lab
kubectl get rs,pods -n k8s-lab
```

查看历史：

```bash
kubectl rollout history deployment/webapp -n k8s-lab
```

回滚：

```bash
kubectl rollout undo deployment/webapp -n k8s-lab
kubectl rollout status deployment/webapp -n k8s-lab
```

意义：

Deployment 不只是创建副本，还负责滚动更新和回滚。它会逐步创建新版本 Pod，同时逐步减少旧版本 Pod，尽量保证服务不中断。

## 第 9 步：今日复盘问题

请你用自己的话回答这些问题：

1. 为什么裸 Pod 删除后不会恢复？
2. Deployment、ReplicaSet、Pod 三者是什么关系？
3. Service 是怎么找到后端 Pod 的？
4. Pod IP 变化后，为什么 Service 仍然能访问？
5. `kubectl describe pod` 的 `Events` 能帮你排查什么问题？
6. `port-forward` 适合什么场景，不适合什么场景？

## 第 10 步：清理或保留

如果你要继续 Day 2，可以保留资源。

如果想完全重来：

```bash
kubectl delete namespace k8s-lab
kubectl apply -f 00-setup/namespace.yaml
```

如果想删除整个本地集群：

```bash
kind delete cluster --name k8s-fast-lab
```

## 今日最小心智模型

记住这条线：

```text
Deployment -> ReplicaSet -> Pod -> Container
                 |
              Service
                 |
          stable access name/IP
```

更直白地说：

- `Pod`：跑容器。
- `Deployment`：保证 Pod 按期望数量和版本运行。
- `Service`：给一组会变化的 Pod 提供稳定入口。

