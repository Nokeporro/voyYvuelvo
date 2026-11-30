#!/usr/bin/env bash
set -Eeuo pipefail

# Comprueba los siete servidores, no solamente el proceso principal del contenedor.
curl --fail --silent --max-time 2 --output /dev/null http://127.0.0.1:8761/
for port in 8080 8081 8083 8084 8085 8086; do
    curl --fail --silent --max-time 2 --output /dev/null "http://127.0.0.1:$port/v3/api-docs"
done
