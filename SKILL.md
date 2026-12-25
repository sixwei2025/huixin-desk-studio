---
name: huixin-desk-studio
display_name: 汇芯桌面翻修与原生小组件工坊
version: 1.0.0
description: macOS 桌面翻修与原生 Swift/AppKit 桌面小组件工坊：先只读盘点桌面文件并经用户确认归档到 3–5 个文件夹，再通过 System Events 切换清透晨曦或东方暮色 Retina 壁纸、为文件夹刷入 4 枚高对比暖象牙白图标，并编译启动可拖拽的深色毛玻璃作战台与「落日专注球」小组件，支持一键无损还原。当用户说「整理 Mac 桌面」「翻修桌面」「装桌面小组件」「做落日专注球」「安装 huixin-desk-studio」时立即使用。
---

# 汇芯桌面翻修与原生小组件工坊（`huixin-desk-studio`）

> 灵感致敬：[AFangTeam/FangDesk2027](https://github.com/AFangTeam/FangDesk2027)（阿方 EricFang），独立原生 Swift/AppKit 实现，遵循 MIT 协议。

## 执行流程（严格按顺序）

1. **只读盘点桌面**：列出 `~/Desktop` 顶层文件与文件夹，绝不未经确认直接移动文件。
2. **输出 3–5 个分类方案**：向用户展示「原项目 → 目标分类文件夹」清单（原文件夹整体移入，不改内部结构），经用户确认后再执行移动，并写入 `~/.local/share/huixin-desk-studio/restore_log.json`。
3. **应用壁纸与高对比图标**：
   ```bash
   python3 scripts/apply_theme.py --theme dawn \
     --folders ~/Desktop/<文件夹1> ~/Desktop/<文件夹2> ~/Desktop/<文件夹3> ~/Desktop/<文件夹4>
   ```
   - 支持 `--theme dawn`（清透晨曦山海）与 `--theme dusk`（东方暮色山海）。
   - 壁纸通过 `System Events` 同步切换全部 macOS 桌面 Space。
4. **编译启动原生小组件**：
   ```bash
   bash scripts/build_widget.sh
   ```
   - 按用户习惯编辑 `~/.config/huixin-desk-studio/config.json`（标题、快捷 App、可选本地服务健康检测 URL、分时段提醒语、彩蛋文案）。
   - 编译完成后验证 `pgrep -lf HuixinDeskWidget` 存活。
5. **随时无损还原**：
   ```bash
   python3 scripts/restore_desktop.py --log ~/.local/share/huixin-desk-studio/restore_log.json
   ```
