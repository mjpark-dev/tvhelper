# 盒子助手 OpenWrt 命令行版（mjpark-dev 维护）

脚本、自更新及仓库内资源从 mjpark-dev/tvhelper 获取。第三方应用和系统软件包仍使用各自的下载源。首次从旧版迁移时，请在新目录中运行下方安装命令。

## 主菜单

![盒子助手主菜单，模拟 NanoPi R5S，ADB 未连接](docs/tvhelper-main.png)

## 精选应用菜单

在主菜单输入 `6` 即可进入精选应用菜单。

![盒子助手精选应用菜单，KRTV 为第 8 项](docs/tvhelper-apps.png)

# ADB多功能一键脚本
<img alt="Static Badge" src="https://img.shields.io/badge/Bash-0?style=flat-square&logoColor=8A2BE2&label=%E7%8E%AF%E5%A2%83&labelColor=000000&color=6F00D2">  <img alt="Static Badge" src="https://img.shields.io/badge/x86%E8%BD%AF%E8%B7%AF%E7%94%B1-0?style=flat-square&logoColor=8A2BE2&label=%E5%9E%8B%E5%8F%B7&labelColor=000000&color=8F4586">  <img alt="Static Badge" src="https://img.shields.io/badge/ARM%E8%BD%AF%E8%B7%AF%E7%94%B1-0?style=flat-square&logoColor=8A2BE2&label=%E5%9E%8B%E5%8F%B7&labelColor=000000&color=8F4586">
<br>

```
wget -O tv.sh https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/tv.sh && chmod +x tv.sh && ./tv.sh
```
### 不带Bash环境的 用下列命令
<img alt="Static Badge" src="https://img.shields.io/badge/sh-0?style=flat-square&logoColor=8A2BE2&label=%E7%8E%AF%E5%A2%83&labelColor=000000&color=009100"> <img alt="Static Badge" src="https://img.shields.io/badge/MT3000-0?style=flat-square&logoColor=8A2BE2&label=%E5%9E%8B%E5%8F%B7&labelColor=000000&color=2828FF"> <img alt="Static Badge" src="https://img.shields.io/badge/MT2500A-0?style=flat-square&logoColor=8A2BE2&label=%E5%9E%8B%E5%8F%B7&labelColor=000000&color=D94600"> <img alt="Static Badge" src="https://img.shields.io/badge/MT6000-0?style=flat-square&logoColor=8A2BE2&label=%E5%9E%8B%E5%8F%B7&labelColor=000000&color=336666">




```
wget -O env.sh https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/env.sh && chmod +x env.sh && ./env.sh
```
> 本套脚本是为了更好的解决原生TV水土不服问题，所以默认我会觉得你的软路由肯定具备科学上网能力。如果上述脚本在下载过程遇到诸如443等提示信息，代表下载失败。
> 请您自行检查代理问题。包括不限于代理模式？更换节点等操作。
> 如果非得在普通非科学的openwrt环境里使用 也不是不行。那就在https地址前面在加入代理吧
### 代理模式请调用如下命令
```bash
wget -O tv.sh https://mirror.ghproxy.com/https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/tv.sh && chmod +x tv.sh && ./tv.sh proxy
```
### 若路由器不带bash环境 则调用
```bash
wget -O env.sh https://mirror.ghproxy.com/https://raw.githubusercontent.com/mjpark-dev/tvhelper/master/shells/env.sh && chmod +x env.sh && ./env.sh proxy
```

## 鸣谢

感谢原作者 [wukongdaily](https://github.com/wukongdaily/tvhelper) 开发盒子助手。

感谢以下项目提供电视应用和桌面：

- [my-tv](https://github.com/yaoxieyoulei/mytv-android)
- [短剧之家 TV](https://github.com/jackherex/duanjuzhijia-down-tv)
- [v2rayNG](https://github.com/2dust/v2rayNG)
- [Clash Meta for Android](https://github.com/MetaCubeX/ClashMetaForAndroid)
- [LocalSend](https://github.com/localsend/localsend)（局域网文件传输）
- [Universal Installer](https://github.com/pass-with-high-score/universal-installer)（Android TV 安装包管理器）
- [Aerial 电视桌面](https://github.com/pengchujin/aerial-tv)

[KRTV](https://github.com/mjpark-dev/KRTV) 由 mjpark-dev 维护，盒子助手提供其 APK 安装入口。
