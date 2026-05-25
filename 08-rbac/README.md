# 08 RBAC

`RBAC` 用来控制谁可以对哪些资源执行哪些操作。

```bash
kubectl apply -f 08-rbac/
kubectl auth can-i get pods --as=system:serviceaccount:k8s-lab:pod-reader -n k8s-lab
kubectl auth can-i delete pods --as=system:serviceaccount:k8s-lab:pod-reader -n k8s-lab
```

观察点：

- `Role` 是命名空间级权限。
- `RoleBinding` 把权限绑定给 ServiceAccount、User 或 Group。
- 最小权限原则：只给需要的 verbs 和 resources。

