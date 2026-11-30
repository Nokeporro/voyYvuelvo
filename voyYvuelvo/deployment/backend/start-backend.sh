#!/usr/bin/env bash
set -Eeuo pipefail

pids=()

stop_services() {
    trap '' TERM INT
    if ((${#pids[@]})); then
        echo "[backend] Deteniendo los procesos Java..."
        kill -TERM "${pids[@]}" 2>/dev/null || true
        for pid in "${pids[@]}"; do
            wait "$pid" 2>/dev/null || true
        done
    fi
}

trap stop_services EXIT
trap 'exit 0' TERM INT

start_service() {
    local name="$1"
    echo "[backend] Iniciando $name"
    java -jar "/app/$name.jar" --spring.output.ansi.enabled=never &
    pids+=("$!")
}

# Eureka inicia antes de los seis clientes para evitar errores de registro inicial.
start_service eureka
eureka_ready=false
for ((attempt = 0; attempt < 60; attempt++)); do
    if ! kill -0 "${pids[0]}" 2>/dev/null; then
        echo "[backend] Eureka termino durante el arranque." >&2
        exit 1
    fi
    if curl --fail --silent --max-time 2 --output /dev/null http://127.0.0.1:8761/; then
        eureka_ready=true
        break
    fi
    sleep 2
done
if [[ "$eureka_ready" != true ]]; then
    echo "[backend] Eureka no estuvo disponible dentro del plazo de arranque." >&2
    exit 1
fi

for service in ms-usuario ms-ruta ms-equipamiento ms-reserva ms-pago api-gateway; do
    start_service "$service"
done

# Si termina cualquier servicio, se detienen los demas y Docker reinicia el backend.
status=0
wait -n "${pids[@]}" || status=$?
echo "[backend] Un servicio termino (codigo $status); reiniciando el conjunto." >&2
if ((status == 0)); then
    status=1
fi
exit "$status"
