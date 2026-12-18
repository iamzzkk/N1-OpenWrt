# 斐讯 N1 旁路由固件

基于 [ImmortalWrt 25.12](https://github.com/immortalwrt/immortalwrt/tree/openwrt-25.12)，使用 [ophub](https://github.com/ophub/amlogic-s9xxx-openwrt) 和 [flippy 6.12.y](https://github.com/ophub/kernel/releases/tag/kernel_flippy) 打包 S905D 镜像。默认 LAN 为 **192.168.10.20/24**，网关为 **192.168.10.1**，请先确认地址没有冲突。

| 组件 | Lite | Full |
|---|---|---|
| [Honk Full](https://github.com/daeuniverse/honk/releases)、doona、[LuCI](https://github.com/daeuniverse/openwrt-packages) | ✓ | ✓ |
| [HomeProxy 和 sing-box](https://github.com/VIKINGYFY/packages/tree/main/luci-app-homeproxy) | ✓ | ✓ |
| Amlogic 管理与网络诊断 | ✓ | ✓ |
| Podman 和 Samba4 | — | ✓ |

两个版本均移除 PassWall。保留配置升级前先备份，旧 dae 规则不会自动迁移。Honk 与 HomeProxy 只启动一个。

## 首次启动

1. 在隔离网络直连 N1，把电脑设为同网段的空闲地址。访问 LuCI 设置 root 强密码，再连接家庭网络。若 root 为空密码，首次交互式登录终端会要求设置密码。保留配置升级不会覆盖已有密码。
2. **[Honk 上游不支持单臂网关](https://github.com/daeuniverse/honk/blob/7b124ba0a597b0e63d8742e81c5edcecafae9058/doc/zh/how-to-start.md#旁路由)**。固件针对 eth0 禁用 ICMP 重定向，将全局 rp_filter 设为 0，接口值仍需实机检查。此设置会放宽源地址校验。仅用于可信内网。
3. 在 LuCI 的 Honk 页面检查 /etc/honk/config.dae。LAN 应为 eth0，WAN 为 auto。默认全直连且服务关闭，先添加节点和分流规则。保留配置升级需手动检查旧接口和监听地址。
4. 运行 `n1-check` 核对内核、BTF、路由及配置。启动 Honk 后再运行一次，核对 bpftool 输出和服务日志。仅将一台测试终端的网关改为 N1，验证 DNS、直连和代理，失败时恢复网关并停用 Honk。可切换到 HomeProxy。
5. 保留原有 Packet Steering。使用 ethtool、htop、iperf3、tcpdump-mini、bpftool-minimal 和 conntrack 比较直连与代理吞吐、CPU 负载和连接状态。

## doona

默认仅监听 127.0.0.1，保留密码认证。按 LuCI 提示在电脑运行下列命令，保持连接并访问 [doona](http://127.0.0.1:9527/ui/)，首次访问立即创建管理员。

```sh
ssh -N -L 9527:127.0.0.1:9527 root@192.168.10.20
```

需要局域网 HTTPS 入口时，可在有证书的管理主机上建立上述隧道，再使用 [Nginx 示例](docs/doona.conf.example)。仅允许可信管理终端，证书和地址按现场替换。固件不会自动开放 9527。

## 构建和更新

- [Actions](https://github.com/iamzzkk/N1-OpenWrt/actions/workflows/armsr_armv8.yml) 可选 Lite、Full 或 Both。手动编译默认勾选 `publish`，master 分支构建成功后自动发布。取消勾选可仅测试。每月 1 日和 16 日北京时间零点定时构建并发布两版。
- 每周自动检测正式版和 beta，跳过 debug。核对 ARM64 musl Full 的 SHA-256 和官方 feed，两个版本均编译打包成功才更新 [versions.env](versions.env)。失败保留原固定版本。回滚时还原该文件并重新测试。
- 下载对应镜像和校验文件，在同目录执行 `sha256sum -c N1-Lite-SHA256SUMS` 或 Full 对应命令，需同时下载清单和构建信息。manifest 记录打包前的 rootfs，实际内核请以镜像来源文件名和开机后的 uname -r 为准。
- Release、发布附件及标签由你手动删除，工作流不按时间或数量清理。Actions 中的临时固件附件保留七天，过期不影响 Release。失败日志可从 Actions 下载。
