# Day 4: Kustomize、Jenkins 发布到 K8s 慢速自学手册

Day 4 把 K8s 和你刚学过的 Jenkins 串起来。重点不是 Jenkins 语法，而是理解 CI/CD 如何改变 K8s 的期望状态。

## 今日目标

完成后你应该能回答：

1. 为什么不同环境不应该复制三套几乎一样的 YAML？
2. Kustomize 的 base 和 overlay 分别是什么？
3. Jenkins 发布到 K8s 的最小闭环是什么？
4. `kubectl set image` 做了什么？
5. 为什么发布后要等待 `rollout status`？

## 第 1 步：理解 Kustomize 目录结构

查看目录：

```bash
find 09-helm-kustomize -maxdepth 4 -type f | sort
```

结构大致是：

```text
base/
  deployment.yaml
  service.yaml
  namespace.yaml
  kustomization.yaml
overlays/dev/
  kustomization.yaml
  patch.yaml
```

意义：

`base` 放通用配置。`overlay` 放环境差异。例如 dev 副本数少一点，prod 副本数多一点，镜像 tag 或环境变量不同。

## 第 2 步：先只渲染，不应用

执行：

```bash
kubectl kustomize 09-helm-kustomize/overlays/dev
```

你会看到 Kustomize 生成出来的完整 YAML。

重点观察：

- Namespace 是 `k8s-lab`
- Deployment 副本数是 `1`
- 容器环境变量里有 `APP_ENV=dev`

意义：

渲染阶段不会改集群，只是让你看最终会提交什么。这一步适合在 CI 里做检查。

## 第 3 步：应用 dev overlay

```bash
kubectl apply -k 09-helm-kustomize/overlays/dev
kubectl rollout status deployment/webapp -n k8s-lab
```

检查结果：

```bash
kubectl get deployment webapp -n k8s-lab -o jsonpath='{.spec.replicas}{" replicas, image="}{.spec.template.spec.containers[0].image}{", APP_ENV="}{.spec.template.spec.containers[0].env[0].value}{"\n"}'
```

预期类似：

```text
1 replicas, image=nginx:1.27-alpine, APP_ENV=dev
```

意义：

Kustomize 没有发明新的 K8s 资源，它只是生成普通 YAML，然后交给 API Server。

## 第 4 步：理解 Jenkins 发布流程

看 Jenkinsfile：

```bash
cat 10-cicd/Jenkinsfile
```

最小发布流程：

```text
Checkout -> Test -> Build Image -> Push Image -> Deploy -> Wait Rollout
```

Jenkins 负责：

- 拉代码
- 测试
- 构建镜像
- 推送镜像
- 改变 K8s 中 Deployment 的镜像版本

K8s 负责：

- 拉镜像
- 创建新 Pod
- 逐步替换旧 Pod
- 保持副本数
- 发布失败时暴露状态

## 第 5 步：本地模拟构建镜像

看示例应用：

```bash
cat apps/webapp/Dockerfile
cat apps/webapp/index.html
```

构建镜像：

```bash
docker build -t k8s-fast-lab-webapp:dev apps/webapp
```

kind 集群使用节点内部的 containerd，不会自动看到宿主机 Docker 镜像。导入镜像：

```bash
docker save k8s-fast-lab-webapp:dev | docker exec -i k8s-fast-lab-control-plane ctr --namespace=k8s.io images import -
```

意义：

真实 Jenkins 环境通常是 `docker push` 到镜像仓库，K8s 再从仓库拉。kind 本地实验可以用导入镜像代替镜像仓库。

## 第 6 步：运行部署脚本

先看脚本：

```bash
cat 10-cicd/deploy.sh
```

执行：

```bash
./10-cicd/deploy.sh k8s-fast-lab-webapp:dev
```

它做了几件事：

1. 确保 namespace 存在。
2. 应用 Deployment 和 Service。
3. 执行 `kubectl set image`。
4. 等待 `kubectl rollout status`。

检查：

```bash
kubectl get deployment webapp -n k8s-lab -o jsonpath='{.spec.replicas}{" replicas, image="}{.spec.template.spec.containers[0].image}{"\n"}'
kubectl get pods -n k8s-lab -l app=webapp
```

预期镜像：

```text
k8s-fast-lab-webapp:dev
```

意义：

`kubectl set image` 修改的是 Deployment 的 Pod 模板。模板变了，Deployment 就会创建新的 ReplicaSet，然后滚动替换旧 Pod。

## 第 7 步：验证页面

端口转发：

```bash
kubectl port-forward -n k8s-lab service/webapp 8080:80
```

另开终端：

```bash
curl http://127.0.0.1:8080
```

你应该看到 `K8s Fast Lab` 页面内容。

测试完按 `Ctrl+C` 停止 port-forward。

## 第 8 步：回滚发布

查看历史：

```bash
kubectl rollout history deployment/webapp -n k8s-lab
```

回滚到上一版：

```bash
kubectl rollout undo deployment/webapp -n k8s-lab
kubectl rollout status deployment/webapp -n k8s-lab
```

意义：

回滚不是 Jenkins 自己重建 Pod，而是让 Kubernetes 把 Deployment 的期望状态切回旧版本。

## 今日复盘问题

1. Kustomize overlay 为什么比复制 YAML 更好维护？
2. CI/CD 中镜像 tag 为什么不能长期用 `latest`？
3. Jenkins 为什么发布后要执行 rollout status？
4. 如果新镜像拉取失败，`kubectl describe pod` 会在哪里提示？
5. 本地 kind 为什么需要手动导入镜像？

## 清理或恢复

如果你想恢复 Day 1 的普通 webapp：

```bash
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl rollout status deployment/webapp -n k8s-lab
```

