#!/bin/bash
# HW9 cleanup.sh - delete everything HW9 created that costs money.
# The Service is deleted FIRST, so GKE removes its load balancer and firewall rules.
PROJECT_ID=${PROJECT_ID:-cedar-pottery-508921-u1}
REGION=${REGION:-us-central1}; ZONE=${ZONE:-us-central1-a}; CLUSTER=${CLUSTER:-hw9-cluster}
G="gcloud --project=$PROJECT_ID --quiet"
echo "==> Kubernetes service + deployment"
if $G container clusters get-credentials $CLUSTER --zone=$ZONE >/dev/null 2>&1; then
  kubectl delete service hw9-web-svc --ignore-not-found --wait=true
  kubectl delete deployment hw9-web --ignore-not-found
fi
echo "==> GKE cluster (takes a few minutes)"
$G container clusters delete $CLUSTER --zone=$ZONE
echo "==> VMs"
$G compute instances delete hw9-listener hw9-client --zone=$ZONE
echo "==> container images, Pub/Sub"
$G artifacts repositories delete hw9 --location=$REGION
$G pubsub subscriptions delete hw9-forbidden-sub
$G pubsub topics delete hw9-forbidden
echo "==> anything left with hw9 in the name (should be empty):"
$G compute instances list --filter="name~hw9" --format="value(name)"
$G container clusters list --format="value(name)" | grep hw9 || true
$G compute forwarding-rules list --format="value(name,description)" | grep -i hw9 || true
echo "Done. (The free service accounts hw9-web-gsa, hw9-gke-nodes, hw9-listener are kept.)"
