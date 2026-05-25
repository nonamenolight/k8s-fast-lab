# 09 Kustomize

`Kustomize` 用于在不复制整套 YAML 的情况下管理不同环境差异。`kubectl` 已内置 Kustomize。

```bash
kubectl apply -k 09-helm-kustomize/overlays/dev
kubectl get deploy webapp -n k8s-lab -o yaml | rg 'replicas|image'
```

目录结构：

```text
base/
  deployment.yaml
  service.yaml
  kustomization.yaml
overlays/dev/
  kustomization.yaml
  patch.yaml
```

你可以把 dev、test、prod 的差异放在不同 overlay 中。

