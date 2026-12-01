#!/bin/bash
# HW9 run_client.sh - run the provided http-client ON THE CLIENT VM against the GKE service.
#   bash run_client.sh [number of requests, default 300]
set -euo pipefail
ZONE=${ZONE:-us-central1-a}
N=${1:-300}
IP=$(kubectl get service hw9-web-svc -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
echo "==> $N requests from VM hw9-client to http://$IP/pages/<0-11999>.html"
gcloud compute ssh hw9-client --zone=$ZONE --quiet --command="
  set -e
  echo \"client VM: \$(hostname)\"
  START=\$(date +%s.%N)
  ./http-client -d $IP -p 80 -b none -w pages -n $N -i 11999 -v > client_out.txt
  END=\$(date +%s.%N)
  echo
  echo 'First 2 responses:'; grep -m 2 -A 6 '^Requesting' client_out.txt
  echo
  echo 'Status codes returned ($N requests):'
  grep -E '^[0-9]{3} ' client_out.txt | sort | uniq -c
  echo
  echo 'Requests per pod (X-Served-By header):'
  grep '^X-Served-By' client_out.txt | sort | uniq -c
  echo
  python3 -c \"print('elapsed: %.1f s' % (\$END - \$START))\""
