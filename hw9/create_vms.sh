#!/bin/bash
# =============================================================================
# HW9 create_vms.sh - the two VMs that are NOT on GKE.                 (Cloud Shell)
#   hw9-listener : runs forbidden_listener.py (the "second app") as a systemd service;
#                  it pulls forbidden-country messages from Pub/Sub and prints an error
#                  message for each one to its standard output (= the VM's journal)
#   hw9-client   : runs the provided http-client against the GKE service
#
#   bash create_vms.sh [path to the Linux http-client, default ~/http-client]
# Safe to re-run.
# =============================================================================
set -euo pipefail
PROJECT_ID=${PROJECT_ID:-cedar-pottery-508921-u1}
ZONE=${ZONE:-us-central1-a}
BUCKET=${BUCKET:-cedar-pottery-508921-u1-pages}
REPO=${REPO:-https://github.com/Avaneesh-Moorthy/cloud-hw9.git}
SUB=hw9-forbidden-sub
CLIENT_BIN=${1:-$HOME/http-client}
LIS_SA="hw9-listener@$PROJECT_ID.iam.gserviceaccount.com"
HERE="$(cd "$(dirname "$0")" && pwd)"
say() { echo; echo "==> $*"; }
exists() { "$@" >/dev/null 2>&1; }
gcloud config set project "$PROJECT_ID" >/dev/null 2>&1

say "1/3 Listener service account: pull from the subscription, append its log file in the bucket"
exists gcloud iam service-accounts describe "$LIS_SA" || {
  gcloud iam service-accounts create hw9-listener --display-name="HW9 forbidden listener VM"; sleep 10; }
gcloud pubsub subscriptions add-iam-policy-binding $SUB --member="serviceAccount:$LIS_SA" \
  --role=roles/pubsub.subscriber --quiet >/dev/null
gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" --member="serviceAccount:$LIS_SA" \
  --role=roles/storage.objectUser --quiet >/dev/null

say "2/3 VM hw9-listener (e2-micro, Debian 12) - startup script installs and starts the listener"
exists gcloud compute instances describe hw9-listener --zone=$ZONE || \
  gcloud compute instances create hw9-listener --zone=$ZONE --machine-type=e2-micro \
    --image-family=debian-12 --image-project=debian-cloud \
    --service-account="$LIS_SA" --scopes=cloud-platform \
    --metadata=repo=$REPO,bucket=$BUCKET,subscription=$SUB \
    --metadata-from-file=startup-script="$HERE/startup_listener.sh"

say "3/3 VM hw9-client (e2-micro, Ubuntu 24.04 - the client needs GLIBC 2.38; no service account)"
exists gcloud compute instances describe hw9-client --zone=$ZONE || \
  gcloud compute instances create hw9-client --zone=$ZONE --machine-type=e2-micro \
    --image-family=ubuntu-2404-lts-amd64 --image-project=ubuntu-os-cloud \
    --no-service-account --no-scopes
if [ -f "$CLIENT_BIN" ]; then
  for i in 1 2 3 4 5 6; do   # a brand-new VM can refuse SSH for the first ~30 s
    gcloud compute scp "$CLIENT_BIN" hw9-client:~/http-client --zone=$ZONE --quiet && break
    echo "  VM not ready for SSH yet, retrying in 15 s..."; sleep 15
  done
  gcloud compute ssh hw9-client --zone=$ZONE --quiet --command='chmod +x ~/http-client && ls -l ~/http-client'
else
  echo "  !! $CLIENT_BIN not found - upload the Linux http-client to Cloud Shell, then re-run:"
  echo "     bash create_vms.sh ~/http-client"
fi

echo
echo "The listener needs ~2 min to install. Watch its output with:"
echo "  gcloud compute ssh hw9-listener --zone=$ZONE --command='sudo journalctl -u hw9-listener -f'"
echo "Run the client with:  bash run_client.sh"
