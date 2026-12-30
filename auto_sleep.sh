#!/bin/bash

MOUSE_IDLE_THRESHOLD=300   # 鼠标静止阈值（秒）
IDLE_THRESHOLD=80          # CPU idle 阈值（%）
CHECK_INTERVAL=30          # 检查间隔（秒）
LOG_FILE="/tmp/auto_sleep.log"

# 启动时清空日志文件
> "$LOG_FILE"

log() {
    echo "$@" | tee -a "$LOG_FILE"
}

log "自动睡眠监控已启动：鼠标静止 ≥${MOUSE_IDLE_THRESHOLD}s 且 CPU idle > ${IDLE_THRESHOLD}% 时睡眠。"

while true; do
    # 鼠标空闲秒数
    raw_idle_ns=$(ioreg -c IOHIDSystem 2>/dev/null | awk '/HIDIdleTime/ {print $NF; exit}')
    mouse_idle=$(( ${raw_idle_ns:-0} / 1000000000 ))

    # CPU idle 百分比（第二次采样避免失真）
    cpu_idle=$(top -l 2 -n 0 2>/dev/null | grep "^CPU usage" | tail -1 \
        | sed -E 's/.*[[:space:]]([0-9]+)\.?[0-9]*%[[:space:]]*idle.*/\1/')
    [[ "$cpu_idle" =~ ^[0-9]+$ ]] || cpu_idle=0

    if [ "$mouse_idle" -ge "$MOUSE_IDLE_THRESHOLD" ]; then
        mouse_status="OK"
    else
        mouse_status="NO"
    fi

    if [ "$cpu_idle" -gt "$IDLE_THRESHOLD" ]; then
        idle_status="✅"
    else
        idle_status="❌"
    fi

    if [ "$mouse_status" = "OK" ] && [ "$idle_status" = "OK" ]; then
        log "[$(date '+%H:%M:%S')] 鼠标：${mouse_idle}s，cpu：${cpu_idle}%，条件：鼠标${mouse_status}，空闲${idle_status}。睡眠"
        pmset sleepnow
        sleep 60
    else
        log "[$(date '+%H:%M:%S')] 鼠标：${mouse_idle}s，cpu：${cpu_idle}%，条件：鼠标${mouse_status}，空闲${idle_status}。next"
    fi


    sleep $CHECK_INTERVAL
done
