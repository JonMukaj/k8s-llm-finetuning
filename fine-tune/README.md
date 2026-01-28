# Kubeflow Fine-Tuning Infrastructure & Training

This repository documents how to provision infrastructure on **GCP**, deploy **Kubeflow**, run **PyTorch jobs (CPU/GPU)**, retrieve results, and clean everything up.

---

## Prerequisites

Make sure you have the following installed and configured locally:

* **Google Cloud SDK (`gcloud`)**
* **Terraform**
* **kubectl**
* **kustomize**
* **Helm**
* A GCP project with sufficient quotas (CPU/GPU as needed)

Authenticate with GCP before starting:

```bash
gcloud auth login
```

---

## 1. Create Infrastructure

Initialize Terraform and provision the Kubernetes cluster.

```bash
terraform init
terraform plan -var-file=<cpu-large|cpu-small|gpu>.tfvars
terraform apply -var-file=<cpu-large|cpu-small|gpu>.tfvars
```

Once the cluster is created, fetch credentials:

```bash
gcloud container clusters get-credentials <cluster-name> \
  --zone us-east1-d \
  --project <project>
```

---

## 2. Deploy Kubeflow

Deploy Kubeflow using server-side apply with retries (required due to the number of CRDs and dependencies).

```bash
cd kubeflow

while ! kustomize build example | \
  kubectl apply --server-side --force-conflicts -f -; do
    echo "Retrying to apply resources"
    sleep 20
done
```

Wait until all Kubeflow components are up and running before proceeding.

---

## 3. Deploy NFS Server (ReadWriteMany Support)

This NFS server is used as an alternative to GCP Filestore to support **ReadWriteMany** volumes.

```bash
cd fine-tune/
kubectl apply -f nfs.yaml
```

Ensure the NFS pod and service are running successfully.

---

## 4. Deploy Distributed PyTorch Job

Jobs are deployed via **Helm** into the Kubeflow user namespace.

### CPU Training

```bash
cd fine-tune/
helm install \
  --namespace kubeflow-user-example-com \
  -f data-chart/cpu-medical_meadow_values.yaml \
  llama2-distributed ./data-chart
```

### GPU Training

```bash
cd fine-tune/
helm install \
  --namespace kubeflow-user-example-com \
  -f data-chart/gpu-medical_meadow_values.yaml \
  llama2-distributed ./data-chart
```

Monitor the job status using:

```bash
kubectl get pods -n kubeflow-user-example-com
```

---

## 5. Retrieve Results

Copy training outputs from the data access pod to your local machine:

```bash
kubectl cp \
  --retries 10 \
  --namespace kubeflow-user-example-com \
  medical-meadow-dataaccess:/tmp/output/ .
```

The results will be stored in the current directory locally.

---

## 6. Cleanup

Destroy all provisioned infrastructure when finished:

```bash
terraform destroy -var-file=kubeflow.tfvars -refresh=false
```

**Warning:** This will permanently delete the Kubernetes cluster and all associated resources.