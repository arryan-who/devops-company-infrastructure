
#!/bin/bash

# DevOps Infrastructure Monitoring Script

HEALTH_URL="${HEALTH_URL:-http://127.0.0.1/health}"

CPU_THRESHOLD=80
MEMORY_THRESHOLD=80
DISK_THRESHOLD=80

LOG_DIR="$(dirname "$0")/../logs"
LOG_FILE="$LOG_DIR/monitor.log"

mkdir -p "$LOG_DIR"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S %Z')] $1" | tee -a "$LOG_FILE"
}

log "========== Monitoring Started =========="

# 1. CPU usage
read -r _ user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 _ < /proc/stat
idle_start=$((idle1 + iowait1))
total_start=$((user1 + nice1 + system1 + idle1 + iowait1 + irq1 + softirq1 + steal1))

sleep 1

read -r _ user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 _ < /proc/stat
idle_end=$((idle2 + iowait2))
total_end=$((user2 + nice2 + system2 + idle2 + iowait2 + irq2 + softirq2 + steal2))

total_diff=$((total_end - total_start))
idle_diff=$((idle_end - idle_start))

if (( total_diff > 0 )); then
    CPU_USAGE=$(( (total_diff - idle_diff) * 100 / total_diff ))
else
    CPU_USAGE=0
fi

log "CPU Usage: ${CPU_USAGE}%"

if (( CPU_USAGE > CPU_THRESHOLD )); then
    log "WARNING: CPU usage exceeded ${CPU_THRESHOLD}%"
fi

# 2. Memory usage
MEMORY_USAGE=$(awk '
/MemTotal/ {total=$2}
/MemAvailable/ {available=$2}
END {
    if (total > 0)
        printf "%.0f", (total-available)*100/total
    else
        print 0
}' /proc/meminfo)

log "Memory Usage: ${MEMORY_USAGE}%"

if (( MEMORY_USAGE > MEMORY_THRESHOLD )); then
    log "WARNING: Memory usage exceeded ${MEMORY_THRESHOLD}%"
fi

# 3. Disk usage
DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

log "Root Disk Usage: ${DISK_USAGE}%"

if (( DISK_USAGE > DISK_THRESHOLD )); then
    log "WARNING: Disk usage exceeded ${DISK_THRESHOLD}%"
fi

# 4. Application health with retries

HTTP_STATUS="000"
APP_HEALTHY=false

for attempt in 1 2 3; do

    HTTP_STATUS=$(curl -sS -o /dev/null -w "%{http_code}" \
        --max-time 5 "$HEALTH_URL" 2>/dev/null || true)

    if [[ "$HTTP_STATUS" == "200" ]]; then
        APP_HEALTHY=true
        log "Application Health: HEALTHY (HTTP $HTTP_STATUS)"
        break
    fi

    if (( attempt < 3 )); then
        log "Health check attempt $attempt failed (HTTP ${HTTP_STATUS:-no response}); retrying..."
        sleep 2
    fi
done

if [[ "$APP_HEALTHY" == false ]]; then
    log "WARNING: Application Health Check FAILED after 3 attempts (HTTP ${HTTP_STATUS:-no response})"
fi

log "========== Monitoring Completed =========="
