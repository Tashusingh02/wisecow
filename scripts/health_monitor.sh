#!/usr/bin/env bash
# System Health Monitor: checks CPU, memory, disk and process count.
# Logs an ALERT when a metric exceeds its threshold.

CPU_THRESHOLD=${CPU_THRESHOLD:-80}
MEM_THRESHOLD=${MEM_THRESHOLD:-80}
DISK_THRESHOLD=${DISK_THRESHOLD:-80}
PROC_THRESHOLD=${PROC_THRESHOLD:-300}
LOG_FILE=${LOG_FILE:-health_monitor.log}

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" | tee -a "$LOG_FILE"
}

# CPU usage: sample /proc/stat twice, one second apart
read -r _ u1 n1 s1 i1 w1 q1 sq1 _ < /proc/stat
sleep 1
read -r _ u2 n2 s2 i2 w2 q2 sq2 _ < /proc/stat
total1=$((u1+n1+s1+i1+w1+q1+sq1))
total2=$((u2+n2+s2+i2+w2+q2+sq2))
idle=$(( (i2+w2) - (i1+w1) ))
total=$(( total2 - total1 ))
cpu=$(( total > 0 ? 100 * (total - idle) / total : 0 ))

# Memory usage (percent)
mem=$(free | awk '/Mem:/ {printf "%d", $3/$2*100}')

# Disk usage of / (percent)
disk=$(df / | awk 'NR==2 {gsub("%",""); print $5}')

# Running processes
procs=$(ps -e --no-headers | wc -l)

log "INFO  cpu=${cpu}% mem=${mem}% disk=${disk}% processes=${procs}"

[ "$cpu"   -gt "$CPU_THRESHOLD" ]  && log "ALERT CPU usage ${cpu}% exceeds ${CPU_THRESHOLD}%"
[ "$mem"   -gt "$MEM_THRESHOLD" ]  && log "ALERT Memory usage ${mem}% exceeds ${MEM_THRESHOLD}%"
[ "$disk"  -gt "$DISK_THRESHOLD" ] && log "ALERT Disk usage ${disk}% exceeds ${DISK_THRESHOLD}%"
[ "$procs" -gt "$PROC_THRESHOLD" ] && log "ALERT Process count ${procs} exceeds ${PROC_THRESHOLD}"
exit 0
