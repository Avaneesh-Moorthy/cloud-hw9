#!/bin/bash
# HW9 demo_curl.sh - show the 200 / 404 / 501 / 400 cases with curl against the GKE service.
#   bash demo_curl.sh
IP=${IP:-$(kubectl get service hw9-web-svc -o jsonpath='{.status.loadBalancer.ingress[0].ip}')}
U="http://$IP"
hr() { echo; echo "------------------------------------------------------------ $*"; }

hr "200: existing file          curl -i $U/pages/123.html"
curl -sS -i "$U/pages/123.html" | head -8; echo "   ..."

hr "404: file that does not exist          curl -i $U/pages/99999.html"
curl -sS -i "$U/pages/99999.html"

for M in PUT DELETE CONNECT OPTIONS TRACE PATCH; do
  hr "501: $M          curl -i -X $M $U/pages/123.html"
  curl -sS -i -X $M "$U/pages/123.html"
done
hr "501: HEAD          curl -I $U/pages/123.html"
curl -sS -I "$U/pages/123.html"

hr "400: banned country          curl -i -H 'X-country: Iran' $U/pages/123.html"
curl -sS -i -H "X-country: Iran" "$U/pages/123.html"
echo
