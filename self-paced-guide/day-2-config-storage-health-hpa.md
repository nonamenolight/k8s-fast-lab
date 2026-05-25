# Day 2: ConfigMap、Secret、PVC、Probe、HPA 慢速自学手册

Day 1 解决了“应用如何跑起来、如何被稳定访问”。Day 2 关注更接近生产的问题：配置怎么传入、数据怎么保存、服务是否健康、负载高时如何扩容。

## 今日目标

完成后你应该能回答：

1. `ConfigMap` 和 `Secret` 的区别是什么？
2. 为什么 Secret 不等于真正的强加密？
3. 容器重建后，普通文件为什么会丢？
4. `PVC` 解决了什么问题？
5. `readinessProbe` 和 `livenessProbe` 有什么区别？
6. `HPA` 为什么依赖 metrics-server？

## 前置检查

```bash
cd /Users/zhiningwu/workspace/projects/k8s/k8s-fast-lab
kubectl get nodes
kubectl get namespace k8s-lab
```

如果 namespace 不存在：

```bash
kubectl apply -f 00-setup/namespace.yaml
```

## 第 1 步：理解 ConfigMap

先看文件：

```bash
cat 04-config-secret/configmap.yaml
```

你会看到：

```yaml
kind: ConfigMap
data:
  APP_ENV: dev
  FEATURE_FLAG: "true"
```

意义：

`ConfigMap` 用来保存非敏感配置，例如环境名、功能开关、普通 URL、日志级别。它让配置从镜像中分离出来，同一个镜像可以在 dev、test、prod 使用不同配置。

创建：

```bash
kubectl apply -f 04-config-secret/configmap.yaml
kubectl get configmap -n k8s-lab
kubectl describe configmap app-config -n k8s-lab
```

不要急着继续，确认你理解：

- ConfigMap 是 K8s 资源
- 它不是容器镜像的一部分
- Pod 可以通过环境变量或文件挂载读取它

## 第 2 步：理解 Secret

先看文件：

```bash
cat 04-config-secret/secret.yaml
```

你会看到：

```yaml
kind: Secret
stringData:
  DB_PASSWORD: change-me-in-real-env
```

创建：

```bash
kubectl apply -f 04-config-secret/secret.yaml
kubectl get secret -n k8s-lab
```

查看 Secret 的 YAML：

```bash
kubectl get secret app-secret -n k8s-lab -o yaml
```

意义：

`Secret` 用来保存敏感配置，例如密码、token、证书。注意：K8s Secret 默认展示为 base64 编码，不等于强加密。生产环境还要考虑：

- etcd 加密
- RBAC 最小权限
- 外部密钥系统
- 避免把 Secret 提交到 Git

## 第 3 步：把 ConfigMap 和 Secret 注入 Pod

先看 Pod 文件：

```bash
cat 04-config-secret/pod.yaml
```

关键字段：

```yaml
envFrom:
  - configMapRef:
      name: app-config
  - secretRef:
      name: app-secret
```

创建 Pod：

```bash
kubectl apply -f 04-config-secret/pod.yaml
```

这个 Pod 会打印环境变量后退出。等待它完成：

```bash
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/config-demo -n k8s-lab --timeout=60s
```

看日志：

```bash
kubectl logs -n k8s-lab config-demo
```

你应该看到类似：

```text
APP_ENV=dev
FEATURE_FLAG=true
DB_PASSWORD length=21
```

意义：

容器不需要知道配置来自哪里，它只读取环境变量。K8s 负责在 Pod 启动时把 ConfigMap 和 Secret 注入进去。

如果你要重新跑：

```bash
kubectl delete pod -n k8s-lab config-demo
kubectl apply -f 04-config-secret/pod.yaml
```

## 第 4 步：理解 PVC

先看 PVC：

```bash
cat 05-storage/pvc.yaml
```

关键字段：

- `accessModes: ReadWriteOnce`
- `storage: 1Gi`

创建：

```bash
kubectl apply -f 05-storage/pvc.yaml
kubectl get pvc -n k8s-lab
```

你应该看到 `STATUS` 是 `Bound`。

意义：

`PVC` 是 Pod 对存储的申请。Pod 不直接关心底层磁盘在哪里，只声明“我要 1Gi 存储”。集群里的 StorageClass 会帮它创建或绑定实际存储。

## 第 5 步：把 PVC 挂载进 Pod

先看文件：

```bash
cat 05-storage/pod.yaml
```

关键字段：

- `volumes`
- `persistentVolumeClaim.claimName`
- `volumeMounts.mountPath: /data`

创建：

```bash
kubectl apply -f 05-storage/pod.yaml
kubectl wait --for=condition=Ready pod/storage-demo -n k8s-lab --timeout=120s
```

写入文件：

```bash
kubectl exec -n k8s-lab storage-demo -- sh -c 'date >> /data/log.txt && cat /data/log.txt'
```

删除 Pod：

```bash
kubectl delete pod -n k8s-lab storage-demo
```

重新创建：

```bash
kubectl apply -f 05-storage/pod.yaml
kubectl wait --for=condition=Ready pod/storage-demo -n k8s-lab --timeout=120s
kubectl exec -n k8s-lab storage-demo -- cat /data/log.txt
```

意义：

Pod 删除了，但 PVC 没删，所以 `/data/log.txt` 还在。生产里数据库、上传文件、队列数据等都需要认真设计持久化方案。

## 第 6 步：理解健康检查

先看文件：

```bash
cat 06-health-autoscale/deployment.yaml
```

重点看：

```yaml
readinessProbe:
  httpGet:
    path: /
    port: 80
livenessProbe:
  httpGet:
    path: /
    port: 80
```

创建：

```bash
kubectl apply -f 06-health-autoscale/deployment.yaml
kubectl apply -f 06-health-autoscale/service.yaml
kubectl rollout status deployment/health-web -n k8s-lab
```

观察：

```bash
kubectl describe pod -n k8s-lab -l app=health-web
```

意义：

`readinessProbe` 判断 Pod 是否可以接流量。如果不 Ready，Service 不会把请求转发给它。

`livenessProbe` 判断容器是否卡死。如果失败次数达到阈值，kubelet 会重启容器。

一句话区分：

- readiness：能不能接流量
- liveness：要不要重启

## 第 7 步：理解 HPA

创建 HPA：

```bash
kubectl apply -f 06-health-autoscale/hpa.yaml
kubectl get hpa -n k8s-lab
```

如果看到：

```text
cpu: <unknown>/50%
```

说明集群缺少 metrics-server。

当前环境我已经安装过 metrics-server。你如果重建了集群，可以执行：

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl patch deployment metrics-server -n kube-system --type=json -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
kubectl rollout status deployment/metrics-server -n kube-system
```

验证指标：

```bash
kubectl top pods -n k8s-lab
kubectl get hpa -n k8s-lab
```

正常时会看到类似：

```text
cpu: 2%/50%
```

意义：

`HPA` 根据指标调整 Deployment 的副本数。这里的目标是 CPU 使用率达到 request 的 50% 左右时扩容。

注意：

HPA 依赖 `resources.requests.cpu`。如果 Deployment 没写 CPU request，HPA 很难计算利用率。

## 今日复盘问题

1. ConfigMap 适合放什么，不适合放什么？
2. Secret 为什么不能直接当成完整安全方案？
3. PVC 和 Pod 的生命周期有什么区别？
4. readinessProbe 失败时，Service 会怎么处理这个 Pod？
5. livenessProbe 失败时，kubelet 会做什么？
6. HPA 为什么需要 metrics-server？

## 清理本日资源

如果你只想清理 Day 2：

```bash
kubectl delete -f 04-config-secret/ --ignore-not-found
kubectl delete -f 05-storage/ --ignore-not-found
kubectl delete -f 06-health-autoscale/ --ignore-not-found
```

如果 PVC 删除卡住，先确认没有 Pod 正在使用它。

