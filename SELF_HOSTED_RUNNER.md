# 下次构建要求：本机 self-hosted runner

> 状态：**要求已记录，尚未执行**。今晚不搭；下次需要发版时先按本文把 runner 接上，再打 tag。

## 目标

- 构建 job 在本机跑，缩短 4–5 分钟的等待；
- **签名与现有 Release 完全一致**：仍使用仓库 Secrets 里的
  `KEYSTORE_BASE64 / KEYSTORE_PASSWORD / KEY_ALIAS / KEY_PASSWORD`，
  workflow 解码后签名，不需要把 `.jks` 下载到仓库或日志里；
- 产物命名、SHA256、证书指纹、补丁、Release 流程保持现有 `release.yml` 不变。

## 前置条件（推荐 WSL2 Ubuntu 24.04）

- 8 核 / 16GB 内存以上，磁盘 ≥ 60GB；
- 已安装：git、JDK 17、Flutter **3.50.1**、Android SDK（platform/build-tools 与现有 CI 对齐）；
- 不需要手动装 bsdiff（补丁 job 继续在 GitHub 托管 runner 上跑）；
- 机器常开；用独立用户跑 runner，不要用管理员/root 日常账号。

> 不建议直接用 Windows 原生跑 Flutter Android 构建：路径、换行、Gradle 守护进程都更容易出问题；WSL2 里按 Linux 流程最稳。

## 接 runner

1. 仓库 `2806577488/keepsake-build` → Settings → Actions → Runners → New self-hosted runner；
2. 选 Linux x64，按页面命令下载并 `config.sh`，建议 labels：
   `self-hosted,linux,x64,keepsake-build`；
3. `./svc.sh install && ./svc.sh start`，确认 Runner 显示 Idle；
4. 只让**本仓库**使用这个 runner；不要给公开 fork 或不可信 PR 跑。

## 改 workflow（只改 build job）

`release.yml` 的 `build` job：

```yaml
  build:
    name: 构建 ${{ matrix.abi }}
    needs: prepare
    if: needs.prepare.outputs.build == 'true'
    # 下次构建改成：
    runs-on: [self-hosted, linux, x64, keepsake-build]
```

`prepare`、两个 `patch`、`release`、`patch-summary` 继续用 `ubuntu-24.04`，不要全搬。

## 验收（必须做）

1. 先发一个测试版本（例如 `v0.4.70`），不要直接覆盖正式大版本；
2. 下载 `cert-<ver>-arm64.txt`，对比 `cert-0.4.69-arm64.txt` 的
   **Signer #1 certificate SHA-256**：
   - 相同 → 签名一致，可继续发布；
   - 不同 → 立即停止，不要发；说明 Secrets 或签名配置被改过；
3. 记录 build job 实际耗时；如果比 GitHub 托管还慢，回退
   `runs-on: ubuntu-24.04`，不要为了“本机”而本机。

## 安全

- self-hosted runner 上**不要**跑 `pull_request` 触发的不可信代码；当前 workflow 只有
  `workflow_dispatch` / `schedule`，保持这样；
- Secrets 仍由 GitHub 注入，不落盘、不进日志；
- 机器上不要保存长期 PAT；runner token 只用于注册；
- 如果机器多人使用，单独建系统用户，限制仓库目录权限。

## 已知坑

- **NDK/CMake 缓存**（`actions/cache` 缓存 `/usr/local/lib/android/sdk/ndk`）在 0.4.69
  实测把 arm job 拖到 671s（上传 1GB 花 396s），已在 `9a61aa1` 撤掉；本机常驻磁盘
  自带缓存，不要再加这个 Actions cache；
- 本机第一次构建要预热 Gradle/Flutter，第一次不一定快，至少跑两次再判断；
- 本机 Flutter/Android SDK 版本必须与 CI 对齐，否则产物会不同。
