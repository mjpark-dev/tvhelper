#!/bin/bash
# 定义红色文本
RED='\033[0;31m'
# 无颜色
NC='\033[0m'
GREEN='\e[38;5;154m'
YELLOW="\e[93m"
BLUE="\e[96m"

if [ -z "$_COMMON_SH_SOURCED" ]; then
    # 标志变量，表示 common.sh 尚未被 source
    _COMMON_SH_SOURCED=1
    SCRIPT_VERSION="2.0.5"

fi
