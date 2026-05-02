#!/usr/bin/env bash
set -euo pipefail

EXEC_A="$1"
EXEC_B="$2"
ARGS_A_STR="$3"   # args séparés par ";"
ARGS_B_STR="$4"
CMAKE_VARS_STR="$5"
NEEDS_FIFO=0
FIFO_ID=""


# Convertit les chaînes ";" en tableaux bash
IFS=';' read -ra ARGS_A    <<< "$ARGS_A_STR"
IFS=';' read -ra ARGS_B    <<< "$ARGS_B_STR"
IFS=';' read -ra CMAKE_VARS <<< "$CMAKE_VARS_STR"

if [ "$NEEDS_FIFO" -eq 1 ]; then
  FIFO_RX_PATH="/run/user/$(id -u)/sut_rx_${FIFO_ID}"
  FIFO_TX_PATH="/run/user/$(id -u)/sut_tx_${FIFO_ID}"

  [ -p "$FIFO_RX_PATH" ] || mkfifo "$FIFO_RX_PATH"
  [ -p "$FIFO_TX_PATH" ] || mkfifo "$FIFO_TX_PATH"

  echo "[INFO] FIFOs créées: rx=$FIFO_RX_PATH tx=$FIFO_TX_PATH" >&2
fi

# Injecte les variables CMake dans l'environnement courant
for var in "${CMAKE_VARS[@]}"; do
    [[ -z "$var" ]] && continue
    export "$var"
    echo "[INFO] Exported: $var"
done

echo "[INFO] Launching EXEC_A: $EXEC_A ${ARGS_A[*]+"${ARGS_A[@]}"}"
"$EXEC_A" "${ARGS_A[@]+"${ARGS_A[@]}"}" &
PID_A=$!

echo "[INFO] Launching EXEC_B: $EXEC_B ${ARGS_B[*]+"${ARGS_B[@]}"}"
"$EXEC_B" "${ARGS_B[@]+"${ARGS_B[@]}"}" &
PID_B=$!

# Attente et collecte des codes de retour
RC=0

cleanup() {
  [ "$NEEDS_FIFO" -eq 1 ] && rm -f "$FIFO_RX_PATH" "$FIFO_TX_PATH"
  echo "[INFO] Cleaned up FIFOs" >&2;
}
trap cleanup EXIT

wait "$PID_A" || { echo "[ERROR] EXEC_A exited with $?"; RC=1; }
wait "$PID_B" || { echo "[ERROR] EXEC_B exited with $?"; RC=1; }

exit $RC