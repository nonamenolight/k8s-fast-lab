# 10 Jenkins To Kubernetes

这一章把你刚学过的 Jenkins 和 K8s 串起来。典型流水线是：

1. Checkout。
2. Test。
3. Build Docker image。
4. Push image。
5. Deploy to Kubernetes。
6. Wait rollout。

示例文件：

- `Jenkinsfile`：声明式流水线模板。
- `deploy.sh`：本地或 Jenkins agent 上可复用的部署脚本。

你需要替换：

- `REGISTRY`：镜像仓库地址。
- `IMAGE_NAME`：镜像名。
- `KUBE_CONTEXT`：目标集群 context。

核心命令：

```bash
kubectl set image deployment/webapp web=$IMAGE -n k8s-lab
kubectl rollout status deployment/webapp -n k8s-lab --timeout=120s
```

这就是 Jenkins 发布到 K8s 的最小闭环。

