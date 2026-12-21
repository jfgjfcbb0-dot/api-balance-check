#!/bin/sh
# ============================================================
# OpenAI 兼容中转站 · 余额查询脚本
# 适用：one-api / new-api / 各类 OpenAI 兼容计费面板
# 计费接口格式：https://你的站点/v1/dashboard/billing
# 注意：不是聊天接口 /v1/chat/completions，也不是站点根地址
# 兼容 sh / bash / mksh（Termux、安卓终端管理器均可）
# 依赖：curl、awk、sed（无需 jq、bc）
# ============================================================

set -u

# ---------- 默认站点留空；可通过参数或环境变量传入，否则运行时询问 ----------
DEFAULT_BASE=""

# ---------- 颜色（非终端或不支持时自动置空） ----------
if [ -t 1 ]; then
  ESC=$(printf '\033')
  C_G="${ESC}[1;32m"; C_Y="${ESC}[1;33m"; C_R="${ESC}[1;31m"
  C_B="${ESC}[1;36m"; C_0="${ESC}[0m"
else
  C_G=""; C_Y=""; C_R=""; C_B=""; C_0=""
fi

# ---------- 取参数：位置参数 > 环境变量 > 运行时手动输入 ----------
BASE="${1:-${BILLING_BASE:-$DEFAULT_BASE}}"
KEY="${2:-${API_KEY:-}}"

# 未提供站点地址时询问
if [ -z "$BASE" ]; then
  printf "请输入计费接口地址（格式：https://你的站点/v1/dashboard/billing，不是聊天接口）: "
  read BASE
fi
if [ -z "$BASE" ]; then
  echo "${C_R}错误：未提供计费接口地址。${C_0}"
  exit 1
fi

# 去掉结尾多余斜杠
BASE="${BASE%/}"

# 未提供 Key 时，交互输入（POSIX read，兼容 sh/bash/mksh）
if [ -z "$KEY" ]; then
  printf "请输入 API Key（粘贴后回车确认）: "
  read KEY
fi
if [ -z "$KEY" ]; then
  echo "${C_R}错误：未提供 API Key。${C_0}"
  exit 1
fi

# ---------- 解析 JSON 数值（无 jq 也能用） ----------
get_num() {
  # $1=json  $2=字段名
  printf '%s' "$1" | sed -E 's/.*"'"$2"'"[[:space:]]*:[[:space:]]*"?([0-9.]+)"?.*/\1/'
}

echo "${C_B}================ 余额查询 ================${C_0}"
echo "站点: $BASE"
echo

# ---------- 1. 额度上限 ----------
SUB=$(curl -s -m 20 "$BASE/subscription" -H "Authorization: Bearer $KEY")
if [ -z "$SUB" ] || printf '%s' "$SUB" | grep -q '"error"'; then
  echo "${C_R}额度接口请求失败，请检查站点地址或 Key 是否正确。${C_0}"
  echo "原始返回: $SUB"
  exit 1
fi

HARD=$(get_num "$SUB" "hard_limit_usd")
[ -z "$HARD" ] && HARD="0"

# ---------- 2. 累计用量 ----------
USE=$(curl -s -m 20 "$BASE/usage?start=2025-01-01&end=2099-12-31" -H "Authorization: Bearer $KEY")
TOTAL=$(get_num "$USE" "total_usage")
[ -z "$TOTAL" ] && TOTAL="0"

# ---------- 单位自适应：用量 > 上限时判定为“美分”，自动 /100 ----------
USED_USD="$TOTAL"
if awk -v t="$TOTAL" -v h="$HARD" 'BEGIN{exit !(t>h && h>0)}'; then
  USED_USD=$(awk -v t="$TOTAL" 'BEGIN{printf "%.8f", t/100}')
fi

# ---------- 余额计算（awk 浮点，无需 bc） ----------
BAL=$(awk -v h="$HARD" -v u="$USED_USD" 'BEGIN{printf "%.4f", h-u}')

# ---------- 输出 ----------
printf "额度上限: ${C_G}$%s${C_0}\n" "$HARD"
printf "累计已用: ${C_Y}$%s${C_0}\n" "$USED_USD"
printf "剩余余额: ${C_R}$%s${C_0}\n" "$BAL"
echo

# 余量预警（余额 < 2 美元提示）
if awk -v b="$BAL" 'BEGIN{exit !(b<2)}'; then
  echo "${C_R}⚠ 余额不足 2 美元，建议尽快充值或更换 Key。${C_0}"
fi
echo "${C_B}============================================${C_0}"
