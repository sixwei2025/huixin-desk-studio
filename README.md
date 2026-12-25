![汇芯桌面翻修与原生小组件工坊](assets/docs/hero-banner.jpg)

# 汇芯桌面翻修与原生小组件工坊（`huixin-desk-studio`）

> **版本**：`v1.0.0`（2026-12-25） ｜ **协议**：[MIT License](LICENSE) ｜ **平台**：macOS 14+（原生 Swift / AppKit）
>
> **真诚致敬原作者**：本项目的「三段式 Mac 桌面翻修思路」与「壁纸异形交互小组件 + 彩蛋」灵感深受 **阿方（EricFang）** 的开源项目 [**AFangTeam/FangDesk2027**](https://github.com/AFangTeam/FangDesk2027) 启发。感谢阿方与所有开源贡献者带来的美学与创意！详见 [NOTICE.md](NOTICE.md)。

---

## 新手安装：把链接发给 AI 对话框就行

不用手动敲命令！打开 **Antigravity / WorkBuddy / Codex / Claude Code**，直接复制下面这句话发给它：

```text
帮我安装并配置 GitHub 仓库 https://github.com/sixwei2025/huixin-desk-studio ：
先只读盘点我的 Mac 桌面文件并给我核对 3-5 个分类归档方案，我确认后再移动文件；
然后换上「清透晨曦山海」壁纸与 4 枚暖象牙白高对比文件夹图标，编译启动 HuixinDeskWidget 原生桌面小组件，
并把我的快捷按钮与彩蛋文案写入 ~/.config/huixin-desk-studio/config.json。
```

---

## 视觉效果一览

### 1. 清透晨曦山海主题（默认）

蔚蓝天际 + 暖金山口 + 深青宝石海面留白。右上角深色毛玻璃作战台、山口可交互「落日专注球」、下方 4 枚高对比暖象牙白文件夹图标各归其位。

![清透晨曦山海桌面效果](assets/docs/preview-coastal-dawn.jpg)

### 2. 东方暮色山海主题（备选）

同一套图标与原生小组件，一键切换至低饱和暮色山海壁纸（`--theme dusk`）。

![东方暮色山海桌面效果](assets/docs/preview-eastern-dusk.jpg)

### 3. 4 枚高对比透明文件夹图标（`1024×1024 RGBA`）

针对深青蓝海面/暗色壁纸专门优化：**暖象牙白磨砂玻璃 + 香槟金细描边 + 琥珀红铜浮雕徽章**，轮廓像素级对齐，一眼清晰醒目。

![4 枚高对比透明文件夹图标展示](assets/docs/icons-showcase.jpg)

### 4. 工作流与安全架构

![工作流架构图](assets/docs/architecture-flow.jpg)

---

## 核心特性

| 特性 | 说明 |
| --- | --- |
| **原生 Swift / AppKit 小组件** | 不依赖 Electron / Node / Python 常驻，本机 `swiftc` 直编，仅 ~200KB，日常离线运行 **零 Token 消耗** |
| **深色高对比毛玻璃** | 锁死 `.darkAqua` 外观与暖金细边，浅色系统模式下也绝不发浅发虚 |
| **壁纸异形交互「落日专注球」** | 悬停在壁纸山口之上；单击开始/暂停倒计时（随进度微沉、色温变暖），右键切换 `15 / 25 / 45 分钟`，自由拖拽记住坐标 |
| **显式图标绑定，告别占位网格** | 启动即绑定 `NSApp.applicationIconImage` 与 `alert.icon`，弹窗始终显示定制「暖金落日山海」App 图标 |
| **全配置驱动，零隐私硬编码** | 读取 `~/.config/huixin-desk-studio/config.json`，快捷 App、可选本地服务健康检测、分时段提醒与彩蛋全部自定义 |
| **全 Space 壁纸切换** | 通过 `System Events` 同步切换所有 macOS 桌面 Space（避开只切单个屏幕的坑） |
| **一键无损还原** | 归档时自动记录 `restore_log.json`，`restore_desktop.py` 只移动、绝不删除任何用户文件 |

---

## 手动运行（开发者参考）

```bash
git clone https://github.com/sixwei2025/huixin-desk-studio.git
cd huixin-desk-studio

# 1. 一键编译并启动原生桌面小组件（自动生成 ~/.config/huixin-desk-studio/config.json）
bash scripts/build_widget.sh

# 2. 一键切换壁纸（dawn 或 dusk）并为 4 个桌面文件夹刷入高对比定制图标
python3 scripts/apply_theme.py --theme dawn \
  --folders ~/Desktop/01-视频与宣传物料 ~/Desktop/02-课程与商业交付 ~/Desktop/03-Skill与工具库 ~/Desktop/04-书稿与临时截图

# 3. 随时安全还原桌面归档文件
python3 scripts/restore_desktop.py --log ~/.local/share/huixin-desk-studio/restore_log.json
```

### 自定义配置（`~/.config/huixin-desk-studio/config.json`）

```json
{
  "title": "今日作战台",
  "serviceCheckUrl": "",
  "serviceLabel": "本地服务",
  "quickActions": [
    { "label": "访达", "appPath": "/System/Library/CoreServices/Finder.app" },
    { "label": "终端", "appPath": "/System/Applications/Utilities/Terminal.app" },
    { "label": "Obsidian", "appPath": "/Applications/Obsidian.app" }
  ],
  "whispers": {
    "morning": "早安，先干今天最重的那一件事 · 点我",
    "afternoon": "点那轮落日，留 25 分钟只干一件事 · 点我",
    "evening": "收尾前，把明天的第一步写下来 · 点我",
    "lateNight": "夜深了，今晚先合上电脑歇一会儿 · 点我"
  },
  "easterEgg": {
    "title": "致正在努力的你",
    "body": "把桌面收拾干净，把今天这一件事做完，就已经很棒了。",
    "button": "收下啦"
  }
}
```

---

## 致谢与致敬

再次真诚感谢 **阿方（EricFang / [AFangTeam](https://github.com/AFangTeam)）** 开源的 [**FangDesk2027**](https://github.com/AFangTeam/FangDesk2027)：

- 正是因为看到阿方把「桌面整理 + 壁纸构图排版 + 异形交互小组件 + 个人彩蛋」这套充满温度的思路无私开源，才激发了本项目用原生 Swift/AppKit 独立打磨出一套零依赖、高对比、可配置、开箱即用的轻量版方案。
- 本仓库所有代码与美术素材均为独立编写与制作，遵循与原项目一致的 **MIT License**，欢迎 Star、Fork、改造与分享。

---

## 关于作者

我是 **袁六伟**，台州汇芯创始人，得到 / 华为的分享老师，多家企业的 AI 落地顾问；累计带出实战学员 **7,000+**，服务企业商单客户 **100+**（覆盖近 **20** 个行业）。

- 微信公众号 / 视频号：**袁六伟**
- GitHub：[https://github.com/sixwei2025](https://github.com/sixwei2025)
- 更新日志：[CHANGELOG.md](CHANGELOG.md)
