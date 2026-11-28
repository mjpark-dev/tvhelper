#!/bin/bash
# wget -O tv.sh https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/tv.sh && chmod +x tv.sh && ./tv.sh
#判断是否为x86软路由
proxy=""
if [ $# -gt 0 ]; then
	proxy="https://mirror.ghproxy.com/"
fi
is_x86_64_router() {
    DISTRIB_ARCH=$(cat /etc/openwrt_release | grep "DISTRIB_ARCH" | cut -d "'" -f 2)
    if [ "$DISTRIB_ARCH" = "x86_64" ]; then
        return 0
    else
        return 1
    fi
}

download_common_shell() {
    if [ ! -f common.sh ]; then
        wget -O common.sh "${proxy}https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/common.sh" && chmod +x common.sh
    fi
    source common.sh
}


#********************************************************

# 定义红色文本
RED='\033[0;31m'
# 无颜色
NC='\033[0m'
GREEN='\e[38;5;154m'
YELLOW="\e[93m"
BLUE="\e[96m"

# 菜单选项数组
declare -a menu_options
declare -A commands
# 安装原生tv必备菜单
declare -a item_options
declare -A commands_essentials
# 替换或恢复系统桌面
declare -a tv_model_options
declare -A tv_model_commands

show_user_tips() {
    read -p "按 Enter 键继续..."
}

# 检查输入是否为整数
is_integer() {
    if [[ $1 =~ ^-?[0-9]+$ ]]; then
        return 0 # 0代表true/成功
    else
        return 1 # 非0代表false/失败
    fi
}

# 判断adb是否安装
check_adb_installed() {
    if opkg list-installed | grep -q "^adb "; then
        return 0 # 表示 adb 已安装
    else
        return 1 # 表示 adb 未安装
    fi
}

# 判断adb是否连接成功
check_adb_connected() {
    if check_adb_installed; then
        # 获取 adb devices 输出,跳过第一行（标题行）,并检查每一行的状态
        local connected_devices=$(adb devices | awk 'NR>1 {print $2}' | grep 'device$')
        # 检查是否有设备已连接并且状态为 'device',即已授权
        if [[ -n $connected_devices ]]; then
            # ADB 已连接并且设备已授权
            return 0
        else
            # ADB 设备未连接或未授权
            return 1
        fi
    else
        # 表示 adb 未安装
        return 1
    fi
}

# 安装adb工具
install_adb() {
    echo -e "${BLUE}绝大多数软路由自带ADB 只有少数OpenWrt硬路由才需要安装ADB${NC}"
    # 调用函数并根据返回值判断
    if check_adb_installed; then
        echo -e "${YELLOW}您的路由器已经安装了ADB工具${NC}"
    else
        opkg update
        echo -e "${YELLOW}正在尝试安装adb${NC}"
        if opkg install adb; then
            echo -e "${GREEN}adb 安装成功!${NC}"
        else
            echo -e "${RED}adb 安装失败,请检查日志以获取更多信息。${NC}"
        fi
    fi
}

# 连接adb
connect_adb() {
    install_adb

    # 尝试自动获取网关地址
    #gateway_ip=$(ip route show default | grep default | awk '{print $3}')
    gateway_ip=$(ip a show br-lan | grep 'inet ' | awk '{print $2}' | cut -d'/' -f1)
    if [ -z "$gateway_ip" ]; then
        echo -e "${RED}无法自动获取网关IP地址，请手动输入电视盒子的完整IP地址：${NC}"
        read ip
    else
        # 提取网关IP地址的前缀
        gateway_prefix=$(echo $gateway_ip | sed 's/\.[0-9]*$//').

        echo -e "${YELLOW}请输入电视盒子的ip地址(${NC}${BLUE}${gateway_prefix}${NC}${YELLOW})的最后一段数字${NC}"
        read end_number
        if is_integer "$end_number"; then
            # 使用动态获取的网关前缀
            ip=${gateway_prefix}${end_number}
        else
            echo -e "${RED}错误: 请输入整数。${NC}"
            return 1
        fi
    fi

    adb disconnect
    echo -e "${BLUE}首次使用,盒子上可能会提示授权弹框,给您半分钟时间来操作...【允许】${NC}"
    adb connect ${ip}

    # 循环检测连接状态
    for ((i = 1; i <= 30; i++)); do
        echo -e "${YELLOW}第${i}次尝试连接ADB,请在设备上点击【允许】按钮...${NC}"
        device_status=$(adb devices | grep "${ip}:5555" | awk '{print $2}')
        if [[ "$device_status" == "device" ]]; then
            echo -e "${GREEN}ADB 已经连接成功啦,你可以放心操作了${NC}"
            return 0
        fi
        sleep 1 # 每次检测间隔1秒
    done
    echo -e "${RED}连接超时,或者您点击了【取消】,请确认电视盒子的IP地址是否正确。如果问题持续存在,请检查设备的USB调试设置是否正确并重新连接adb${NC}"
    return 1
}

# 一键修改NTP服务器地址
modify_ntp() {
    echo -e "${BLUE}它的作用在于:解决安卓原生TV时间不正确和网络受限问题${NC}"
    if check_adb_connected; then
        adb shell settings put global ntp_server ntp3.aliyun.com || { echo "设置写入失败，已停止重启"; return 1; }
        adb shell settings put global captive_portal_mode 1 || { echo "设置写入失败，已停止重启"; return 1; }
        adb shell settings put global captive_portal_detection_enabled 1 || { echo "设置写入失败，已停止重启"; return 1; }
        # 设置一个返回204 空内容的服务器
        adb shell settings put global captive_portal_use_https 0 || { echo "设置写入失败，已停止重启"; return 1; }
        adb shell settings put global captive_portal_http_url http://connect.rom.miui.com/generate_204 || { echo "设置写入失败，已停止重启"; return 1; }
        echo -e "${GREEN}NTP服务器地址已经成功修改为国内,重启后请检查盒子的系统时间和时区${NC}"
        echo -e "${RED}正在重启您的电视盒子或者电视机,请稍后.......${NC}"
        # 5秒倒计时
        for i in {5..1}; do
            echo -e "${RED}$i${NC} 秒后将重启设备"
            sleep 1
        done
        adb shell reboot || { echo "重启命令失败"; return 1; }
        sleep 2 # 给点时间让重启命令发出
        disconnect_adb
        exit
    else
        echo "没有检测到已连接的设备。请先连接ADB"
        connect_adb
    fi
}

# 显示当前时区
show_timezone() {
    adb shell getprop persist.sys.timezone
}

#断开adb连接
disconnect_adb() {
    if check_adb_installed; then
        adb disconnect >/dev/null 2>&1
        echo "ADB 已经断开"
    else
        echo -e "${YELLOW}您还没有安装ADB${NC}"
    fi
}

# 添加主机名映射(解决安卓原生TV首次连不上wifi的问题)
add_dhcp_domain() (
    local staging records section
    staging=$(mktemp -d) || return 1
    trap 'rm -rf "$staging"' EXIT
    records=$(uci -P "$staging" show dhcp) || return 1
    if grep -Eq "^dhcp\.@domain\[[0-9]+\]\.name='time\.android\.com'$" <<< "$records"; then
        echo "已有相同域名记录"; return 0
    fi
    section=$(uci -P "$staging" add dhcp domain) && [[ -n "$section" ]] &&
        uci -P "$staging" set "dhcp.$section.name=time.android.com" &&
        uci -P "$staging" set "dhcp.$section.ip=203.107.6.88" &&
        uci -P "$staging" commit dhcp || { echo "写入 DHCP 域名记录失败"; return 1; }
    echo "已添加 time.android.com → 203.107.6.88"
)


show_menu_keycode() {
    echo -e "${BLUE}使用背景:${NC}\n${YELLOW}许多国产App还保留了菜单键的功能\n而原生TV盒子系统似乎逐渐放弃适配菜单键\n因此很多盒子附带的遥控器不会标配菜单键\n\n所以开发此功能,它会模拟触发菜单键\n请在盒子上观察是否有效,可反复执行${NC}"
    echo -e "${GREEN}输入字母【m】模拟菜单键 或者输入q退出。${NC}"
    if check_adb_connected; then
        while true; do

            read str
            if [[ $str == "q" ]]; then
                echo -e "${GREEN}退出输入模式。${NC}"
                break # 当用户输入q时退出循环
            elif [[ $str == "m" ]]; then
                adb shell input keyevent KEYCODE_MENU || { echo "菜单键发送失败"; return 1; }
                echo -e "${GREEN}菜单键已发送! 继续输入m模拟菜单键 或者输入q退出。${NC}"
            else
                echo -e "${RED}请输入m或者输入q退出${NC}"
            fi
        done
    else
        connect_adb
    fi
}

# 向电视盒子输入英文
input_text() {
    echo -e "${BLUE}注意注意注意！请弹出键盘后再执行!每次输入会自动清空上次结果${NC}"
    if check_adb_connected; then
        while true; do
            echo -e "仅支持英文字符和常规简单网址 不能支持 & * ? ,不建议重度使用此功能,重度使用请使用蓝牙键盘\n${YELLOW}复杂链接请使用应用自身的导入功能。${NC}\n ADB不适合处理特殊字符,且Openwrt下的adb版本也较低) \n输入【q】退出。输入【qk】删除20个字符。输入【blue】搜索蓝牙键盘。请您输入"
            read str

            if [[ $str == "q" ]]; then
                echo -e "${GREEN}退出输入模式。${NC}"
                break # 当用户输入q时退出循环
            elif [[ $str == "qk" ]]; then
                # 删除20个字符
                for i in {1..20}; do
                    adb shell input keyevent KEYCODE_DEL
                done
                echo -e "${RED}哈哈!你可真够懒的!已帮你删除20个字符。继续输入或者输入q退出。${NC}"
            elif [[ $str == "blue" ]]; then
                # 蓝牙
                adb shell input keyevent KEYCODE_PAIRING
                echo -e "${YELLOW}已进入蓝牙配对模式。请在电视屏幕或显示器上根据提示配对您的蓝牙键盘${NC}"
            else
                after_str=$(convert_str "$str")
                if adb shell input text "$after_str"; then
                    echo -e "${GREEN}[OK] 已发送! 继续输入或者输入q退出。${NC}"
                else
                    # 如果adb命令失败，提醒用户
                    echo -e "${RED}输入有误或adb命令执行失败，请检查设备连接或输入的字符。${NC}"
                fi
            fi
        done
    else
        connect_adb
    fi
}

convert_str() {
    local str="$1"
    # 直接处理特殊字符，对于不确定的转义尝试去除反斜线
    local ss=$(echo "$str" |
        sed 's/[?]/\\\?/g' |
        sed 's/[<]/\\</g' |
        sed 's/[>]/\\>/g' |
        sed 's/[|]/\\\|/g' |
        sed 's/[~]/\\\~/g' |
        sed 's/[\^]/\\\^/g' |
        sed 's/  \$/$$/g' |
        sed 's/  __/__ /g')
    echo "$ss"
}

# 安装apk
install_apk() (
    local dir
    check_adb_connected || connect_adb || return 1
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    wget -O "$dir/app.apk" "${proxy}$1" && [[ -s "$dir/app.apk" ]] || { echo "APK 下载失败"; return 1; }
    adb install -r "$dir/app.apk"
)

# 批量安装apk功能
install_all_apks() (
    local file ok=0 failed=0
    check_adb_connected || connect_adb || return 1
    shopt -s nullglob
    local -a files=(/tmp/upload/*.apk)
    (( ${#files[@]} )) || { echo "/tmp/upload 中没有 APK"; return 1; }
    for file in "${files[@]}"; do
        echo "正在安装：${file##*/}"
        if adb install -r "$file"; then ((++ok)); else ((++failed)); fi
    done
    echo "安装成功 $ok 个，失败 $failed 个"
    (( failed == 0 ))
)



# 安装emotn store
install_emotn_store() {
    echo -e "${BLUE}安装过程若出现弹框,请点击详情后选择【仍然安装】即可${NC}"
    install_apk "https://app.keeflys.com/20220107/com.overseas.store.appstore_1.0.40_a973.apk" "com.overseas.store.appstore"
}


# 安装play商店图标
show_playstore_icon() {
    echo -e "${BLUE}这个apk仅用于google tv系统。因为google tv系统在首页并不会显示自家的谷歌商店图标${NC}"
    install_apk "https://github.com/mjpark-dev/tvhelper/raw/master/apks/play-icon.apk" "com.android.vending.wk"
}

# 安装my-tv
# release地址、包名、apk命名前缀
install_mytv_latest_apk() {
    echo -e "${YELLOW}项目地址:https://github.com/yaoxieyoulei/mytv-android/ ${NC}"
    install_apk "https://github.com/yaoxieyoulei/mytv-android/releases/download/tv2.2.4/mytv-android-tv-2.2.4-all-sdk21.apk" "top.yogiczy.mytv"
}

# 安装bbll




#根据release地址和命名前缀获取apk地址
get_apk_url_by_name_prefix() {
    if [ $# -eq 0 ]; then
        echo "需要提供GitHub releases页面的URL作为参数。"
        return 1
    fi

    local releases_url=$1
    local name_prefix=$2

    # 使用curl获取重定向的URL
    latest_url=$(curl -Ls -o /dev/null -w "%{url_effective}" "$releases_url")

    # 使用sed从URL中提取tag值,并保留前导字符'v'
    tag=$(echo $latest_url | sed 's|.*/v|v|')

    # 检查是否成功获取到tag
    if [ -z "$tag" ]; then
        echo "未找到最新的release tag。"
        return 1
    fi

    # 拼接APK下载链接
    local repo_path=$(echo "$releases_url" | sed -n 's|https://github.com/\(.*\)/releases/latest|\1|p')
    apk_download_url="https://github.com/${repo_path}/releases/download/${tag}/${name_prefix}${tag}.apk"

    echo "$apk_download_url"
}

# 添加emotn域名
add_emotn_domain() {
    local file found=0
    for file in /usr/share/passwall/rules/proxy_host /etc/ssrplus/black.list; do
        [[ -f "$file" ]] || continue
        found=1
        grep -Fxq 'keeflys.com' "$file" && continue
        if [[ -s "$file" && -n $(tail -c 1 "$file") ]]; then
            printf '\n' >> "$file" || return 1
        fi
        printf '%s\n' 'keeflys.com' >> "$file" || return 1
        echo "已添加域名到 $file"
    done
    (( found )) || { echo "未找到 PassWall 或 SSRP 规则文件"; return 1; }
}

get_status() {
    if check_adb_connected; then
        adb_status="${GREEN}已连接且已授权${NC}"
    else
        adb_status="${RED}未连接${NC}"
    fi
    echo -e "*      与电视盒子的连接状态:$adb_status"
}

# 获取电视盒子型号
get_tvbox_model_name() {
    if check_adb_connected; then
        # 获取设备型号
        local model=$(adb shell getprop ro.product.model)
        # 获取设备制造商
        local manufacturer=$(adb shell getprop ro.product.manufacturer)
        # 清除换行符
        model=$(echo $model | tr -d '\r' | tr -d '\n')
        manufacturer=$(echo $manufacturer | tr -d '\r' | tr -d '\n')
        echo -e "*      当前电视盒子型号:${BLUE}$manufacturer $model${NC}"
    else
        echo -e "*      当前电视盒子型号:${BLUE}请先连接ADB${NC}"
    fi
}

# 获取电视盒子时区
get_tvbox_timezone() {
    if check_adb_connected; then
        # 获取设备时区
        device_timezone=$(adb shell getprop persist.sys.timezone)
        # 获取设备系统时间，格式化为“年月日 时:分”
        device_time=$(adb shell date "+%Y年%m月%d日 %H:%M")

        echo -e "*      当前电视盒子时区:${YELLOW}$device_timezone${NC}"
        echo -e "*      当前电视盒子时间:${YELLOW}$device_time${NC}"
    else
        echo -e "*      当前电视盒子时区:${BLUE}请先连接ADB${NC}"
        echo -e "*      当前电视盒子时间:${BLUE}请先连接ADB${NC}"
    fi
}

# 能否访问Github
check_github_connected() {
    # Ping GitHub域名并提取时间
    ping_time=$(ping -c 1 raw.githubusercontent.com | grep 'time=' | awk -F'time=' '{print $2}' | awk '{print $1}')

    if [ -n "$ping_time" ]; then
        echo -e "*      当前路由器访问Github延时:${BLUE}${ping_time}ms${NC}"
    else
        echo -e "*      当前路由器访问Github延时:${RED}超时${NC}"
    fi
}

##获取软路由型号信息
get_router_name() {
    if is_x86_64_router; then
        model_name=$(grep "model name" /proc/cpuinfo | head -n 1 | awk -F: '{print $2}' | sed 's/^[ \t]*//;s/[ \t]*$//')
        echo "$model_name"
    else
        model_info=$(cat /tmp/sysinfo/model)
        echo "$model_info"
    fi
}

# 安装mix apps 用于显示全部app
install_mixapps() (
    local dir result status
    local url="https://github.com/mjpark-dev/tvhelper/raw/master/apks/mix.xapk"
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    wget -O "$dir/mix.xapk" "${proxy}$url" || { echo "Mix-Apps 下载失败"; return 1; }
    unzip -q "$dir/mix.xapk" -d "$dir" || { echo "Mix-Apps 解压失败"; return 1; }
    local -a apks=("$dir"/*.apk)
    [[ -f "${apks[0]}" ]] || { echo "安装包中没有 APK"; return 1; }
    echo "正在安装 Mix-Apps…"
    result=$(adb install-multiple "${apks[@]}" 2>&1)
    status=$?
    printf '%s\n' "$result"
    if (( status != 0 )); then
        echo "Mix-Apps 安装失败"
        return "$status"
    fi
    if ! grep -Eq '^[[:space:]]*Success[[:space:]]*$' <<< "$result"; then
        echo "ADB 未确认安装成功"
        return 1
    fi
    echo "Mix-Apps 安装成功"
)

install_localsend() {
    local sdk version abis abi arch
    local -a candidates
    check_adb_connected || connect_adb || return 1
    sdk=$(adb shell getprop ro.build.version.sdk | tr -d '\r')
    [[ "$sdk" =~ ^[0-9]+$ && "$sdk" -ge 21 ]] || { echo "请连接一台 Android 5.0 或以上的设备。"; return 1; }
    version=1.19.0
    (( sdk >= 24 )) || version=1.17.0
    abis=$(adb shell getprop ro.product.cpu.abilist | tr -d '\r')
    IFS=, read -ra candidates <<< "$abis"
    for abi in "${candidates[@]}"; do
        case "$abi" in
            arm64-v8a) arch=arm64v8 ;;
            armeabi-v7a) arch=arm32v7 ;;
            x86_64) arch=x64 ;;
            *) continue ;;
        esac
        install_apk "https://github.com/localsend/localsend/releases/download/v$version/LocalSend-$version-android-$arch.apk"
        return $?
    done
    echo "没有匹配的 LocalSend 安装包：$abis"
    return 1
}

install_universal_installer() {
    local sdk
    check_adb_connected || connect_adb || return 1
    sdk=$(adb shell getprop ro.build.version.sdk | tr -d '\r')
    [[ "$sdk" =~ ^[0-9]+$ && "$sdk" -ge 24 ]] || { echo "请连接一台 Android 7.0 或以上的电视。"; return 1; }
    install_apk "https://github.com/pass-with-high-score/universal-installer/releases/download/v2.0.2/tv-release.apk"
}

install_youtube_firetv() {
    echo -e "${BLUE}Fire TV版本Youtube无需谷歌框架 可用于所有安卓5.0以上电视盒子 ${NC}"
    install_apk "https://github.com/mjpark-dev/tvhelper/raw/master/apks/youtube.apk" "com.amazon.firetv.youtube"
}

install_mytvsuper() {
    install_app_bundle "https://github.com/mjpark-dev/tvhelper/raw/master/apks/mytvsuper/mytvsuper.apk" \
        "https://github.com/mjpark-dev/tvhelper/raw/master/apks/mytvsuper/split_config.xhdpi.apk" \
        "https://github.com/mjpark-dev/tvhelper/raw/master/apks/mytvsuper/split_config.zh.apk"
}

install_app_bundle() (
    local dir url file
    local -a apks=()
    check_adb_connected || connect_adb || return 1
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    for url in "$@"; do
        file="$dir/${url##*/}"
        wget -O "$file" "${proxy}$url" && [[ -s "$file" ]] || { echo "分包下载失败：${url##*/}"; return 1; }
        apks+=("$file")
    done
    adb install-multiple -r "${apks[@]}"
)

install_krtv() (
    check_adb_connected || connect_adb
    local serial dir
    serial=$(adb get-serialno) && [[ -n "$serial" && "$serial" != unknown ]] || { echo "请只连接一台已授权的电视。"; return 1; }
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    echo "正在下载 KRTV…"
    wget -O "$dir/KRTV.apk" "${proxy}https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/apks/KRTV-1.0.apk" || return 1
    (cd "$dir" && echo '9d203366a41e8e6b5c1953664066c2226f16ce493416cdb7984e5e76fe40a6c9  KRTV.apk' | sha256sum -c -) || { echo "安装包校验失败。"; return 1; }
    adb -s "$serial" install -r "$dir/KRTV.apk"
)

install_aerial_tv() (
    check_adb_connected || connect_adb
    local serial sdk variant dir
    serial=$(adb get-serialno) && [[ -n "$serial" && "$serial" != unknown ]] || { echo "请只连接一台已授权的电视。"; return 1; }
    sdk=$(adb -s "$serial" shell getprop ro.build.version.sdk | tr -d '\r')
    if ! [[ "$sdk" =~ ^[0-9]+$ ]] || (( sdk < 14 )); then
        echo "无法确认电视运行 Android 4.0 或以上版本。"
        return 1
    elif (( sdk < 21 )); then
        variant=lite
        echo "此设备适用 Aerial Lite 测试版。"
    else
        variant=standard
    fi
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    echo "正在下载 Aerial ($variant)…"
    wget -O "$dir/aerial.apk" "https://aerial.qust.me/download/aerial-$variant.apk" && [ -s "$dir/aerial.apk" ] || return 1
    adb -s "$serial" install -r "$dir/aerial.apk"
)

install_release_apk() (
    local app=$1 repo=$2
    local -a candidates
    check_adb_connected || connect_adb
    local serial sdk abis abi url release assets dir
    serial=$(adb get-serialno) && [[ -n "$serial" && "$serial" != unknown ]] || { echo "请只连接一台已授权的电视。"; return 1; }
    if [[ "$repo" == jackherex/duanjuzhijia-down-tv ]]; then
        sdk=$(adb -s "$serial" shell getprop ro.build.version.sdk | tr -d '\r')
        [[ "$sdk" =~ ^[0-9]+$ && "$sdk" -ge 26 ]] || { echo "请确认电视运行 Android 8.0 或以上版本。"; return 1; }
    fi
    abis=$(adb -s "$serial" shell getprop ro.product.cpu.abilist | tr -d '\r')
    IFS=, read -ra candidates <<< "$abis"
    [[ "$repo" == 2dust/v2rayNG || "$repo" == MetaCubeX/ClashMetaForAndroid ]] && candidates+=(universal)
    command -v jsonfilter >/dev/null || { echo "此功能需要 OpenWrt 的 jsonfilter 软件包。"; return 1; }
    dir=$(mktemp -d) || return 1
    trap 'rm -rf "$dir"' EXIT
    release="https://api.github.com/repos/$repo/releases/latest"
    wget -O "$dir/release.json" "$release" || { echo "无法获取$app 的发布信息。"; return 1; }
    assets=$(jsonfilter -i "$dir/release.json" -e '@.assets[*].browser_download_url') || return 1
    for abi in "${candidates[@]}"; do
        case "$abi" in arm64-v8a|armeabi-v7a|x86|x86_64|universal) ;; *) continue ;; esac
        while IFS= read -r url; do
            [[ "$url" == "https://github.com/$repo/releases/download/"* ]] || continue
            case "$repo/${url##*/}" in
                2dust/v2rayNG/*fdroid*) continue ;;
                MetaCubeX/ClashMetaForAndroid/cmfa-*-meta-"$abi"-release.apk|2dust/v2rayNG/v2rayNG_*_"$abi".apk|jackherex/duanjuzhijia-down-tv/*"$abi"*.apk)
                    echo "正在下载$app ($abi)…"
                    wget -O "$dir/tv.apk" "${proxy}$url" && [ -s "$dir/tv.apk" ] || return 1
                    adb -s "$serial" install -r "$dir/tv.apk"
                    return $?
                    ;;
            esac
        done <<< "$assets"
    done
    echo "发布页中没有与电视架构 $abis 匹配的 APK。"
    return 1
)

# 菜单
menu_options=(
    "安装ADB"
    "连接ADB"
    "断开ADB"
    "给软路由增加Emotn Store域名"
    "给软路由添加主机名映射(自定义挟持域名,仅限主路由模式)"
    "安装Android原生TV必备精选Apps"
    "一键修改NTP(限原生TV,需重启)"
    "安装Play商店图标(仅google tv使用)"
    "自定义批量安装/tmp/upload目录下的所有apk"
    "替换系统桌面"
    "向TV端输入文字(限英文)"
    "模拟菜单键"
    "更新脚本"
)

commands=(
    ["安装ADB"]="install_adb"
    ["连接ADB"]="connect_adb"
    ["断开ADB"]="disconnect_adb"
    ["给软路由增加Emotn Store域名"]="add_emotn_domain"
    ["给软路由添加主机名映射(自定义挟持域名,仅限主路由模式)"]="add_dhcp_domain"
    ["安装Android原生TV必备精选Apps"]="android_tv_essentials"
    ["一键修改NTP(限原生TV,需重启)"]="modify_ntp"
    ["向TV端输入文字(限英文)"]="input_text"
    ["模拟菜单键"]="show_menu_keycode"
    ["安装Play商店图标(仅google tv使用)"]="show_playstore_icon"
    ["自定义批量安装/tmp/upload目录下的所有apk"]="install_all_apks"
    ["更新脚本"]="update_sh"
    ["替换系统桌面"]="replace_system_ui_menu"
)
# 安装原生tv必备apps
item_options=(
    "安装Emotn Store应用商店"
    "安装my-tv(yaoxieyoulei)"
    "安装Mix-Apps用于显示全部应用"
    "安装短剧之家 TV"
    "安装 v2rayNG"
    "安装 Clash Meta for Android"
    "安装 Aerial 电视桌面"
    "安装 KRTV"
    "安装 myTVSuper"
    "安装 YouTube（Fire TV 版）"
    "安装 Universal Installer（电视版）"
    "安装 LocalSend（局域网传输）"
    "返回主菜单"
)

commands_essentials=(
    ["安装Emotn Store应用商店"]="install_emotn_store"
    ["安装my-tv(yaoxieyoulei)"]="install_mytv_latest_apk"
    ["安装短剧之家 TV"]="install_release_apk 短剧之家TV jackherex/duanjuzhijia-down-tv"
    ["安装 v2rayNG"]="install_release_apk v2rayNG 2dust/v2rayNG"
    ["安装 Universal Installer（电视版）"]="install_universal_installer"
    ["安装 LocalSend（局域网传输）"]="install_localsend"
    ["安装 KRTV"]="install_krtv"
    ["安装 myTVSuper"]="install_mytvsuper"
    ["安装 YouTube（Fire TV 版）"]="install_youtube_firetv"
    ["安装 Aerial 电视桌面"]="install_aerial_tv"
    ["安装 Clash Meta for Android"]="install_release_apk ClashMeta MetaCubeX/ClashMetaForAndroid"
    ["安装Mix-Apps用于显示全部应用"]="install_mixapps"
)

# 替换或恢复系统桌面
tv_model_options=(
    "替换/恢复 索尼Sony电视系统桌面"
    "替换/恢复 小米(盒子/电视)系统桌面"
    "替换/恢复 小米盒子国际版系统桌面"
    "替换/恢复 GoogleTV系统桌面"
    "替换/恢复 安卓原生TV系统桌面(原生类型TV通用)"
    "返回主菜单"
)

tv_model_commands=(
    ["替换/恢复 索尼Sony电视系统桌面"]="replace_sony_ui"
    ["替换/恢复 小米(盒子/电视)系统桌面"]="replace_xiaomi_ui"
    ["替换/恢复 小米盒子国际版系统桌面"]="replace_xiaomi_global_ui"
    ["替换/恢复 GoogleTV系统桌面"]="toggle_googletv_system_ui"
    ["替换/恢复 安卓原生TV系统桌面(原生类型TV通用)"]="replace_normal_androidtv_ui"
)

# 定义安卓原生TV必备子菜单函数
android_tv_essentials() {
    while true; do
        echo -e "${GREEN}原生TV必备精选Apps:${NC}"
        for i in "${!item_options[@]}"; do
            echo "    ($((i + 1))) ${item_options[$i]}"
        done

        echo "请选择一个选项,或按q返回主菜单:"
        read -r choice

        # 检查输入是否为退出命令
        if [[ "$choice" == "q" ]]; then
            break
        fi

        # 检查输入是否为数字
        if ! [[ $choice =~ ^[0-9]+$ ]]; then
            echo -e "    ${RED}请输入有效数字!${NC}"
            continue
        fi

        # 检查数字是否在有效范围内
        if [[ $choice -lt 1 ]] || [[ $choice -gt ${#item_options[@]} ]]; then
            echo -e "    ${RED}选项超出范围!${NC}"
            echo -e "    ${YELLOW}请输入 1 到 ${#item_options[@]} 之间的数字。${NC}"
            continue
        fi

        # 处理返回主菜单
        if [[ $choice -eq ${#item_options[@]} ]]; then
            break
        fi

        local selected_option="${item_options[$((choice - 1))]}"
        command_item_run="${commands_essentials["$selected_option"]}"

        # 检查是否存在对应的命令并执行
        if [ -z "$command_item_run" ]; then
            echo -e "    ${RED}无效选项,请重新选择。${NC}"
        else
            eval "$command_item_run"
        fi
    done
}

# 根据品牌替换系统桌面
replace_system_ui_menu() {
    while true; do
        echo -e "${GREEN}目前支持替换桌面的电视盒子或电视品牌如下:${NC}"
        for i in "${!tv_model_options[@]}"; do
            echo "    ($((i + 1))) ${tv_model_options[$i]}"
        done

        echo "请选择一个选项,或按q返回主菜单:"
        read -r choice

        # 检查输入是否为退出命令
        if [[ "$choice" == "q" ]]; then
            break
        fi

        # 检查输入是否为数字
        if ! [[ $choice =~ ^[0-9]+$ ]]; then
            echo -e "    ${RED}请输入有效数字!${NC}"
            continue
        fi

        # 检查数字是否在有效范围内
        if [[ $choice -lt 1 ]] || [[ $choice -gt ${#tv_model_options[@]} ]]; then
            echo -e "    ${RED}选项超出范围!${NC}"
            echo -e "    ${YELLOW}请输入 1 到 ${#tv_model_options[@]} 之间的数字。${NC}"
            continue
        fi

        # 处理返回主菜单
        if [[ $choice -eq ${#tv_model_options[@]} ]]; then
            break
        fi

        local selected_option="${tv_model_options[$((choice - 1))]}"
        local command_item_run="${tv_model_commands["$selected_option"]}"

        # 检查是否存在对应的命令并执行
        if [ -z "$command_item_run" ]; then
            echo -e "    ${RED}无效选项,请重新选择。${NC}"
        else
            eval "$command_item_run"
        fi
    done
}

replace_xiaomi_ui() {
    local system_ui_package="com.mitv.tvhome"
    toggle_system_ui "${system_ui_package}"
}

replace_xiaomi_global_ui() {
    local system_ui_package="com.google.android.tvlauncher"
    toggle_system_ui "${system_ui_package}"
}

replace_sony_ui() {
    local system_ui_package="com.dangbei.TVHomeLauncher"
    toggle_system_ui "${system_ui_package}"
}

replace_xiaomi_global_ui() {
    replace_normal_androidtv_ui
}

replace_normal_androidtv_ui() {
    local system_ui_package="com.google.android.tvlauncher"
    toggle_system_ui "${system_ui_package}"
}



check_emotnui_installed() {
    local pkg=com.oversea.aslauncher packages
    packages=$(adb shell pm list packages) || return 1
    if ! tr -d '\r' <<< "$packages" | grep -Fxq "package:$pkg"; then
        install_apk "https://github.com/mjpark-dev/tvhelper/raw/master/apks/ui.apk" || return 1
    fi
    local enabled
    enabled=$(adb shell pm list packages -e) || return 1
    tr -d '\r' <<< "$enabled" | grep -Fxq "package:$pkg" || { echo "备用桌面未启用"; return 1; }
    adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -p "$pkg" | grep -Eq '^Status: ok[[:space:]]*$' || { echo "无法启动备用桌面"; return 1; }
}

toggle_googletv_system_ui() {
    toggle_system_ui com.google.android.apps.tv.launcherx com.google.android.tungsten.setupwraith
}

# 替换或恢复系统桌面
toggle_system_ui() {
    local launcher=$1 setup=$2 disabled
    disabled=$(adb shell pm list packages -d) || return 1
    if tr -d '\r' <<< "$disabled" | grep -Fxq "package:$launcher"; then
        adb shell pm enable "$launcher" || return 1
        if [[ -n "$setup" ]]; then adb shell pm enable "$setup" || return 1; fi
    else
        check_emotnui_installed || return 1
        adb shell pm disable-user --user 0 "$launcher" || return 1
        if [[ -n "$setup" ]] && ! adb shell pm disable-user --user 0 "$setup"; then
            adb shell pm enable "$launcher"
            return 1
        fi
    fi
    adb shell input keyevent KEYCODE_HOME
}

update_sh() {
    echo "正在更新脚本..."
    local tmp
    tmp=$(mktemp "${0}.XXXXXX") || return 1
    if wget -O "$tmp" "${proxy}https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/tv.sh" &&
        [ -s "$tmp" ] && bash -n "$tmp" && chmod +x "$tmp" && mv -f "$tmp" "$0"; then
        exec "$0" ${proxy}
    fi
    rm -f "$tmp"
    echo "更新失败。"
    return 1
}
# 处理菜单
handle_choice() {
    local choice=$1
    # 检查输入是否为空
    if [[ -z $choice ]]; then
        echo -e "${RED}输入不能为空,请重新选择。${NC}"
        return
    fi

    # 检查输入是否为数字
    if ! [[ $choice =~ ^[0-9]+$ ]]; then
        echo -e "${RED}请输入有效数字!${NC}"
        return
    fi

    # 检查数字是否在有效范围内
    if [[ $choice -lt 1 ]] || [[ $choice -gt ${#menu_options[@]} ]]; then
        echo -e "${RED}选项超出范围!${NC}"
        echo -e "${YELLOW}请输入 1 到 ${#menu_options[@]} 之间的数字。${NC}"
        return
    fi

    local selected_option="${menu_options[$choice - 1]}"
    local command_to_run="${commands[$selected_option]}"

    # 检查是否存在对应的命令
    if [ -z "$command_to_run" ]; then
        echo -e "${RED}无效选项,请重新选择。${NC}"
        return
    fi

    # 使用eval执行命令
    eval "$command_to_run"
}

get_script_mode(){
    if [ -n "$proxy" ]; then
        echo -e " 代理模式"
    else
        echo -e ""
    fi
}


show_menu() {
    download_common_shell
    mkdir -p /tmp/upload
    clear
    echo "***********************************************************************"
    echo -e "*      ${YELLOW}盒子助手OP版 当前版本:v${SCRIPT_VERSION}$(get_script_mode)${NC}        "
    echo -e "*      ${GREEN}专治安卓原生TV盒子在大陆使用的各种水土不服${NC}         "
    echo -e "*      ${RED}请确保电视盒子和OpenWrt路由器处于${NC}${BLUE}同一网段${NC}\n*      ${RED}且电视盒子开启了${NC}${BLUE}USB调试模式(adb开关)${NC}         "
    echo "**********************************************************************"
    echo
    echo "*      当前的路由器型号: $(get_router_name)"
    echo "$(get_status)"
    echo "$(get_tvbox_model_name)"
    echo "$(get_tvbox_timezone)"
    echo
    echo "**********************************************************************"
    echo "请选择操作："
    for i in "${!menu_options[@]}"; do
        echo -e "${BLUE}$((i + 1)). ${menu_options[i]}${NC}"
    done
}

while true; do
    show_menu
    read -p "请输入选项的序号(输入q退出): " choice
    if [[ $choice == 'q' ]]; then
        disconnect_adb
        echo -e "${GREEN}您已退出盒子助手,下次运行 ./tv.sh 即可 或者运行 ./tv.sh proxy${NC}"
        echo
        break
    fi
    handle_choice $choice
    echo "按任意键继续..."
    read -n 1 # 等待用户按键
done
