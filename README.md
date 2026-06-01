# sys-vpn2

在 GitHub Codespaces 上跑一个最小可用的远程代理出口，本地电脑通过 `chisel` 隧道接入，再由 `mihomo` 代为访问外网。

这个实现按你提供的文档思路走，但做了一个更安全的收敛：

- 只有 `chisel` 入口端口会公开给 Codespaces。
- `mihomo` 只监听 `127.0.0.1`，不直接暴露到公网。
- 默认规则是 `MATCH,DIRECT`，所以不依赖额外机场节点，流量直接使用 Codespace 自身出口。

## 仓库里的脚本

- `scripts/install_proxy.sh`：下载 `mihomo` 和 `chisel` 到仓库内的 `.tools/bin`
- `scripts/start_proxy.sh`：生成本地密钥、写入 `mihomo` 配置、启动代理进程、尝试将 `8080` 设为 public
- `scripts/stop_proxy.sh`：停止代理进程

## 在 Codespace 里启动

```bash
chmod +x scripts/*.sh
./scripts/install_proxy.sh
./scripts/start_proxy.sh
```

启动后会输出：

- 你的 `chisel` 公网地址
- 本地电脑要执行的 `chisel client` 命令
- 本地代理端口，默认是 `127.0.0.1:1080`

脚本会把运行时文件放在这些目录：

- `.proxy.env`：自动生成的密钥和端口配置
- `.runtime/mihomo/config.yaml`：实际生效的 `mihomo` 配置
- `.runtime/logs/`：运行日志

## 本地电脑怎么连

在本地安装 `chisel` 后，执行 `./scripts/start_proxy.sh` 输出的那条命令，格式类似：

```bash
chisel client --auth 'proxy:xxxxx' https://your-codespace-8080.app.github.dev 1080:127.0.0.1:7890
```

然后把本地软件代理设置为：

```text
http://127.0.0.1:1080
socks5://127.0.0.1:1080
```

## 说明

- 如果 `gh codespace ports visibility` 没有成功，去 Codespaces 的 `Ports` 面板把 `8080` 手动改成 `Public`。
- 这个方案主要适合测试和学习，不适合长期稳定使用。
- 如果后面你要接入自己的代理节点，可以直接改 `.runtime/mihomo/config.yaml` 的 `proxies` 和 `rules`。
