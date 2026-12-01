#!/bin/bash
# HW9 show_logs.sh - the 404 / 501 / 400 entries the web pods wrote to Cloud Logging,
# and the last messages printed by the forbidden-country listener VM.
PROJECT_ID=${PROJECT_ID:-cedar-pottery-508921-u1}
ZONE=${ZONE:-us-central1-a}
echo "==> Cloud Logging: logName=projects/$PROJECT_ID/logs/hw9-web-server, severity>=WARNING (last hour)"
gcloud logging read "logName=\"projects/$PROJECT_ID/logs/hw9-web-server\" AND severity>=WARNING" \
  --project="$PROJECT_ID" --freshness=1h --limit=${LIMIT:-25} \
  --format="table(timestamp.date('%H:%M:%S'):label=TIME, severity, jsonPayload.status:label=STATUS, jsonPayload.method:label=METHOD, jsonPayload.path:label=PATH, jsonPayload.country:label=COUNTRY, jsonPayload.pod:label=POD)"
echo
echo "==> counts by severity (last hour)"
for S in WARNING ERROR CRITICAL; do
  printf "  %-9s %s\n" $S "$(gcloud logging read "logName=\"projects/$PROJECT_ID/logs/hw9-web-server\" AND severity=$S" \
    --project="$PROJECT_ID" --freshness=1h --limit=1000 --format='value(timestamp)' | wc -l)"
done
echo
echo "==> forbidden-country listener on VM hw9-listener (its standard output)"
gcloud compute ssh hw9-listener --zone=$ZONE --quiet \
  --command='sudo journalctl -u hw9-listener --no-pager -o cat -n ${N:-15}'
