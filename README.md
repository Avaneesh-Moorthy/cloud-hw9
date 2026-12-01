# CS528 HW9: the HW4 file server as a container on GKE

Everything is in [`hw9/`](hw9/).

| File | What it is |
|---|---|
| `web_server.py` | HW4 web server (GET/POST files from the bucket, 404 / 501 / 400 + Cloud Logging, banned countries → Pub/Sub), adapted for a container: port 8080, settings from flags or env, `X-Served-By: <pod>` header, browser test page |
| `Dockerfile`, `requirements.txt` | container image (python:3.12-slim, non-root) |
| `forbidden_listener.py`, `listener_requirements.txt` | second app (HW3/HW4): pulls forbidden-country messages from Pub/Sub and prints an error message to stdout. Runs on VM `hw9-listener` |
| **`setup_gke.sh`** | **creates and starts the GKE deployment** using only gcloud + kubectl (no YAML file); `sed` adds the pod identity |
| `create_vms.sh`, `startup_listener.sh` | listener VM + client VM |
| `run_client.sh` | runs the provided `http-client` on the client VM (300 requests) |
| `demo_curl.sh` | curl demo of 200 / 404 / 501 (all 7 methods) / 400 |
| `show_logs.sh` | Cloud Logging entries for the errors + the listener's output |
| `cleanup.sh` | deletes everything |

## Run (Cloud Shell)

```bash
git clone https://github.com/Avaneesh-Moorthy/cloud-hw9.git && cd cloud-hw9/hw9
bash setup_gke.sh            # image -> Artifact Registry, GKE cluster, deployment, LoadBalancer (~12 min)
bash create_vms.sh ~/http-client
bash run_client.sh 300
bash demo_curl.sh
bash show_logs.sh
bash cleanup.sh
```

## How the identity is fixed without editing YAML

```bash
kubectl create deployment hw9-web --image=$IMAGE --replicas=2 --port=8080 --dry-run=client -o yaml -- \
    python web_server.py --port 8080 --bucket $BUCKET --prefix pages/ --topic projects/$PROJECT/topics/hw9-forbidden \
  | sed "s|^    spec:$|    spec:\n      serviceAccountName: hw9-ksa|" \
  | kubectl apply -f -
```

The Kubernetes service account `hw9-ksa` is annotated with `iam.gke.io/gcp-service-account=hw9-web-gsa@…`. The
Google service account allows it `roles/iam.workloadIdentityUser`, so the pods act as `hw9-web-gsa` with only the
roles they need: `storage.objectViewer` on the bucket, `pubsub.publisher` on the topic, and `logging.logWriter`.
