# K8s 自学手册

这里放慢节奏版的练习说明。每份文档都包含：

- 每一步要执行什么命令
- 执行前先看哪个 YAML
- 预期会看到什么
- 这一步的意义
- 常见错误和排查方向

建议顺序：

1. [Day 1: Pod、Deployment、Service](./day-1-pod-deployment-service.md)
2. [Day 2: ConfigMap、Secret、PVC、Probe、HPA](./day-2-config-storage-health-hpa.md)
3. [Day 3: Ingress、RBAC](./day-3-ingress-rbac.md)
4. [Day 4: Kustomize、Jenkins 发布到 K8s](./day-4-kustomize-cicd.md)
5. [Day 5: 综合复盘和排障清单](./day-5-review-troubleshooting.md)

学习方式：

1. 先读一个小节。
2. 执行其中的命令。
3. 对照“意义”和“观察点”确认自己理解。
4. 能用自己的话解释后，再进入下一小节。

不要追求一次全跑完。K8s 的关键是建立对象之间的关系模型。

当前环境已验证：

- kind 集群：`kind-k8s-fast-lab`
- 学习命名空间：`k8s-lab`
- metrics-server：已安装，HPA 能显示 CPU 指标
- ingress-nginx：已安装，Ingress 可通过 port-forward 验证

