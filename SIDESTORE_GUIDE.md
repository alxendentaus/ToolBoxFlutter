# ToolBox 安装指南：SideStore + 免费 Apple ID + 桌面小组件

> 更新于 2026-12-15。本文针对 **Windows 电脑 + 免费 Apple ID + iPhone**，目标是让 App 的桌面小组件能读到倒计时数据。
>
> **为什么必须用 SideStore 而不是 Sideloadly**：桌面小组件（Widget）和主 App 是两个独立进程，靠 App Group 共享数据。Sideloadly 免费签名**不会授予 App Group 权限**（实测报 "No App Group"），所以小组件永远读不到数据（诊断码 G1C0）。SideStore / AltStore 会主动帮你申请 App Group 并写进 `ALTAppGroups`，这正是 ToolBox 小组件适配的机制。

---

## 0. 先看懂诊断码（装好后小组件显示的数字）

| 诊断码 | 含义 | 对策 |
|---|---|---|
| `G1C0` | 没有 App Group 权限 | 你当前用的就是 Sideloadly 签的。换 SideStore 重签即可解决 |
| `G1C1` | 有容器但主 App 没写进去 | 打开 App 添加一个倒计时，等 15 分钟小组件刷新 |
| `G2C1` | 重签改了 group 名导致不匹配 | 小组件代码已遍历所有候选 group，重新装一次应该就好 |
| 显示真实倒计时 | 完全正常 ✅ | 无需处理 |

---

## 1. 准备清单（工具 + 来源，别下错）

| 项目 | 说明 | 下载来源 |
|---|---|---|
| **iTunes（苹果官网独立版）** | Windows 上提供 USB 通信驱动，iloader 依赖它。**不要 Microsoft Store 版**，装了先卸载 | apple.com/music/itunes |
| **iloader** | 电脑端工具，一键装 SideStore + 放配对文件。作者 nab138，MIT 开源 | **iloader.app** 或 github.com/nab138/iloader/releases（Windows 版 EXE/MSI） |
| **SideStore.ipa** | 不用手动下，iloader 会自动下载安装 | — |
| **回环 VPN**（二选一，见第 4 节） | SideStore 刷新 App 必需 | WireGuard（App Store）或你已有的代理工具 |
| **你的 Apple ID** | 免费即可，邮箱区分大小写，需设锁屏密码 | — |
| **USB 数据线 + Wi-Fi** | 首次装电脑用 USB，之后刷新必须连 Wi-Fi | — |

> ⚠️ **两个 2026 年的新变化，旧教程都过时了**：
> 1. **LocalDevVPN 已于 2026-12-10 从 App Store 下架**，新装走第 4 节的替代方案（推荐 WireGuard）。
> 2. **旧的 Anisette 服务器 `ani.sidestore.io` 已失效**，登录前必须按第 5 节换成 `new.ani.sidestore.io`，否则报 503。

**设备要求**：iOS/iPadOS 15.0+，设了锁屏密码，首次安装要 USB 连电脑。

---

## 2. 电脑端：用 iloader 装 SideStore 本体（只需一次）

1. 官网装 **iTunes（非商店版）**，装完重启电脑。
2. 装 **iloader**。
3. USB 线连 iPhone → 解锁 → 手机弹"信任此电脑"点**信任**，输入锁屏密码。
4. 打开 iloader → 左侧**登录 Apple ID**（邮箱大小写敏感，开双重认证会要 6 位验证码）。
   - 手机要设了锁屏密码，否则 iloader 选不到设备（报 `MissingValue`）。
5. 选中你的设备 → 点 **"Install SideStore (Stable)"**（稳定版，不要 Nightly/Beta）。
6. 等进度走完三步：下载 SideStore → 签名安装 → **放置配对文件**。
   - 配对文件 iloader 会自动放好，不用你手动弄。
   - 弹"证书达到上限"时，弹窗默认全选，**点 Cancel 或只留要吊销的那张**，别直接 Continue（会把证书全吊销）。

---

## 3. 手机端：信任 + 开发者模式

7. **设置 → 通用 → VPN 与设备管理 → 开发者 App**：点你自己的 Apple ID → **信任 / 允许并重启** → 输密码确认。
8. **设置 → 隐私与安全性 → 开发者模式**（iOS 16+）：打开 → 重启 → 重启后再确认开启。
   - iOS 15 没这一项，跳过。
   - 如果列表里找不到"开发者模式"，先回桌面点一次 SideStore（它会提示需要开发者模式），再来看就有了。

---

## 4. 回环 VPN（SideStore 刷新必需，LocalDevVPN 已下架）

SideStore 靠一个本机回环 VPN 假装"有台电脑在给手机签名"，**每次安装/刷新 App 都必须连着它 + Wi-Fi**。LocalDevVPN 下架后，用下面任一种：

### 方案 A：WireGuard（推荐，免费、长期在架）

1. App Store 装 **WireGuard**。
2. 从 SideStore 官方取本地回环配置 `.conf`：
   - 装好 SideStore 后进 **Settings → EMProxy (WireGuard) Server → Export WireGuard Config**，把配置导出/分享到"文件"App；
   - 或用官方仓库的 `sidestore.conf` 模板（内容核心是把 `10.7.0.1` 设为本机地址）。
3. WireGuard 里 **+ → Import config from file** → 选中刚导出的 `.conf` → 打开开关连接。
4. 进 SideStore **Settings → Connection Config**：
   - **Use Local VPN 关掉**
   - **Device IP 填 `10.7.0.1`**（关键：LocalDevVPN 1.3.0 有把 Device IP 当隧道地址的坑，手动填 10.7.0.1）

### 方案 B：你已有代理工具（Shadowrocket / Loon / sing-box / Stash 等）

- **Shadowrocket**：设置 → 其它 → 开启 **"包含路由 10.7.0.1/32"**；
- **Loon**：用插件 IP Rewrite 把 `10.7.0.1` 设为 reflect；
- **sing-box**：TUN 配置里加 `tun.loopback-address: ["10.7.0.1"]`；
- SideStore 里同样按方案 A 第 4 步设 Connection Config。

> 注意：iOS 同一时刻只能开一个 VPN。如果你平时挂着代理，刷新 SideStore 时就用它本身做回环，别再叠 LocalDevVPN。

---

## 5. Anisette 服务器设置（登录报 503 必做）

苹果 2026 年 10–11 月改了设备身份校验，旧服务器失效。**先改服务器，再登录**：

1. 连上第 4 节的回环 VPN + Wi-Fi。
2. 打开 SideStore → **Settings → User Customizations → On-Device Anisette：关掉**（提示重启就重启）。
3. **Settings → Anisette Servers**：选 **SideStore (New)** = `https://new.ani.sidestore.io`。
   - 不行就换备选 `https://mac-ani.jkcoxson.com`（有人只有这个能通）。
   - **拉到底把 Enable Auto Rotation 关掉**，防止自动切回失效服务器。
4. **User Customizations → Anisette Client Configuration → Remote Server Sync → Fetch**，成功后 **Save as Overrides**。
   - Client Info 应显示 `<MacBookPro13,3> <com.apple.AuthKit/1 (com.apple.akd/1.0)>`；若还显示 `macOS;26.6` 就手动改成上面这串。
5. **User Customizations → Reset adi.pb**，**勾选 keep headers**（不勾旧的失效身份会回来）。
6. 从多任务界面**强制退出 SideStore 再重开**，确认 Client Info 正常后，只点**一次 Sign in** 登录。
   - 登录会要验证码，验证方式选 Apple Devices。
   - **失败别连点**——反复认证会触发苹果风控锁号，等 5–15 分钟再试。

---

## 6. 首次刷新 SideStore（完成初始化）

1. 回环 VPN 保持连接 + Wi-Fi。
2. 打开 SideStore → **My Apps（我的应用）**。
3. 点 SideStore 自己旁边的 **"7 DAYS"** 计数器手动刷新一次。
4. 弹"撤销/新建签名证书"点 **Yes / Refresh Now**。
   - 刷新中 SideStore 闪退一次是正常的，回桌面重开即可。
5. 成功后 SideStore 会跳回主屏并给一条通知。

---

## 7. 安装 ToolBox IPA（关键：扩展选项要选对）

1. 从 Codemagic 下载构建产物 `ToolBox-unsigned.ipa`（传到手机"文件"App，或通过 SideStore 的 Source/网盘都行）。
2. SideStore → **My Apps → 右上角 +** → 选中 IPA。
3. 弹出 **"App Contains Extensions"（应用包含扩展）** 时，**选第二个**：

   > **Keep App Extensions (Register App ID for Each Extension)**

   - ✅ 这个：Widget 拿到自己的 App ID，能拿到 App Group → **小组件正常工作**
   - ❌ Use Main Profile：小组件被 iOS 静默忽略，不显示
   - ❌ Remove App Extensions：直接把小组件剥掉

   > 名额说明：免费账号每周最多 10 个 App ID、最多 3 个活跃 App（SideStore 自己算 1 个）。选"为每个扩展注册"会多吃 1 个名额，但这是小组件能用的唯一选择。

4. 等签名安装完成。SideStore 0.6.4+ 可在 Settings → User Customizations 关掉 "Customize App Extensions"，以后不再每次询问（默认按"注册每个扩展"处理）。

---

## 8. 验证小组件是否通了

1. 打开 ToolBox → 添加一个倒计时（比如"🎊 元旦"）。
2. 回桌面 → 长按空白处 → **+ → 找 ToolBox → 添加小组件**。
3. 等最多 15 分钟（WidgetKit 刷新间隔），看小组件：
   - 显示真实倒计时（如 `🎊 元旦` + 数字）→ **成功** ✅
   - 还显示诊断码 → 对照第 0 节表格处理

---

## 9. 日常续签（每 7 天，手机上就能做）

- 到期前连 **Wi-Fi + 回环 VPN**，打开 SideStore → My Apps → 点 ToolBox 的剩余天数，或 **Refresh All**。
- 别等到第 7 天最后一刻，提前 1–2 天刷。
- 证书正常 7 天有效；SideStore 自己也要保持刷新。

### 常见报错速查

| 报错 | 处理 |
|---|---|
| `503` / `Apple didn't give valid end provisioning data` | Anisette 服务器没换，回第 5 节；或苹果限流，等 5–15 分钟 |
| `No Wi-Fi or VPN Connection` / `1414` / `AFC Connection Failure` | 确认回环 VPN 连着 + Wi-Fi；重启 SideStore、重启 VPN；必要时 iloader 重放配对文件 |
| 配对文件失效（更新/重置手机后） | iloader → Delete Stored Pairing → 重连信任 → Manage Pairing File → SideStore 行点 Place |
| 小组件空白但主 App 正常 | group 名问题，重新用 SideStore 签一次；或看诊断码 |

---

## 附：为什么这样就通了（原理速记）

- 你的 App 源码里，主 App（home_widget）和小组件（SwiftUI Widget）都用 `group.com.example.toolbox` 声明 App Group。
- Sideloadly 签名把这个 entitlement 丢了 → 容器不存在 → 小组件读到 nil（G1C0）。
- SideStore 免费签名会申请一个"原名 + 你的 Team ID"的新 group，写进 `Info.plist` 的 `ALTAppGroups`。
- 小组件代码会遍历所有候选 group（默认 + `ALTAppGroups`）读取数据，所以不管 group 名被改成什么，都能对上 → 读到倒计时。
- 这就是"源码在手"的优势：大多数别人做的 App 写死 group 名，换 SideStore 也救不了；你的 App 已经做了适配。
