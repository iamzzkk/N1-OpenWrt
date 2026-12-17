# 项目简介

本固件适配斐讯 N1 旁路由模式，追求轻量，不具备 PPPoE、WiFi 相关功能。仅包含默认皮肤及以下 luci-app：

- [luci-app-amlogic](https://github.com/ophub/luci-app-amlogic)：系统更新、文件传输、CPU 调频等
- [luci-app-honk](https://github.com/daeuniverse/openwrt-packages/tree/2feceaca37f9f54754a95a574a86220f508854ac/luci-app-honk) 管理 [Honk Full v0.1.0-beta.7](https://github.com/daeuniverse/honk/releases/tag/v0.1.0-beta.7)，使用 ARM64 musl 静态版，内嵌 **doona**。
- [HomeProxy](https://github.com/VIKINGYFY/packages/tree/main/luci-app-homeproxy) 和 [sing-box](https://github.com/VIKINGYFY/packages/tree/main/sing-box) 来自同一次 main 分支检出。
- [luci-app-podman](https://github.com/Zerogiven-OpenWRT-Packages/luci-app-podman)：容器管理
- luci-app-samba4：存储共享

## 启用 Honk 和 doona

首次安装默认关闭 Honk。先备份旧 dae 配置，在 LuCI 中编辑 `/etc/honk/config.dae`，检查网卡、节点和分流规则，再启动 Honk。旧配置不会自动迁移。建议同一时间只启用一个透明代理。

本固件将原生 API 限制在回环地址，保留密码认证。启用 Honk 后，在电脑上运行 `ssh -N -L 9527:127.0.0.1:9527 root@N1的实际IP`，保持连接并打开 [doona](http://127.0.0.1:9527/ui/)。保留配置升级时请核对实际监听地址。

# 致谢

本项目基于 [ImmortalWrt-25.12](https://github.com/immortalwrt/immortalwrt/tree/openwrt-25.12) 源码编译，使用 ophub 的[脚本](https://github.com/ophub/amlogic-s9xxx-openwrt)和 flippy 的[内核](https://github.com/ophub/kernel/releases/tag/kernel_flippy)打包成完整固件，感谢开发者们的无私分享。

flippy 固件的更多细节参考[恩山论坛帖子](https://www.right.com.cn/forum/thread-4076037-1-1.html)。
