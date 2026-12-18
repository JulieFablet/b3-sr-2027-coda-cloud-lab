#!/bin/bash
URL="http://codashop-julie-alb-1982739570.us-east-1.elb.amazonaws.com/"
while true; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL")
  [ "$code" = "200" ] && v=1 || v=0
  aws cloudwatch put-metric-data --region us-east-1 \
    --namespace CodaShop/Canary --metric-name Up --value $v
  echo "$(date +%T) HTTP $code -> $v"
  sleep 60
done
