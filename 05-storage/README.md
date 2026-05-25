# 05 Storage

容器文件系统会随容器重建而丢失。`PersistentVolumeClaim` 用来向集群申请持久化存储。

```bash
kubectl apply -f 05-storage/pvc.yaml
kubectl apply -f 05-storage/pod.yaml
kubectl get pvc,pods -n k8s-lab
kubectl exec -n k8s-lab storage-demo -- sh -c 'date >> /data/log.txt && cat /data/log.txt'
```

删除并重建 Pod 后再查看 `/data/log.txt`，观察数据是否保留：

```bash
kubectl delete pod -n k8s-lab storage-demo
kubectl apply -f 05-storage/pod.yaml
kubectl exec -n k8s-lab storage-demo -- cat /data/log.txt
```

注意：不同本地集群的默认 StorageClass 行为可能不同。

