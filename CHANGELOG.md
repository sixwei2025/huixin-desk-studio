# Changelog

## v1.0.1 (2026-12-26)

- 优化右上角菜单栏「小太阳」图标点击交互：取消常驻 `statusItem.menu`，改为左键直接弹出 / 收起桌面组件与「落日专注球」，不再多经过一层菜单。
- 左键弹出时自动浮到最前（避免被当前普通应用窗口挡住）；再次左键点击收起隐藏。
- 右键（或 `Control` + 左键）才弹出功能菜单，并新增「放回桌面壁纸层」快捷项。

## v1.0.0 (2026-12-25)

- 首个正式开源版本发布，向 [AFangTeam/FangDesk2027](https://github.com/AFangTeam/FangDesk2027)（阿方 EricFang）的桌面翻修思路致敬。
- 新增原生 macOS Swift/AppKit 桌面常驻小组件 `HuixinDeskWidget`：
  - 锁死 `.darkAqua` 深色高对比毛玻璃卡片，在浅色/深色系统模式下均清晰锐利。
  - 可交互异形「落日专注球」组件（15 / 25 / 45 分钟切换、随进度沉降变色、自由拖拽并持久化坐标）。
  - 显式绑定 `NSApp.applicationIconImage` 与 `alert.icon`，彻底解决 macOS 弹窗空白网格占位图标问题。
  - 全配置驱动（`~/.config/huixin-desk-studio/config.json`），零硬编码个人隐私信息。
- 内置两套 `2560×1664 Retina` 壁纸（清透晨曦山海 & 东方暮色山海）与 4 枚像素级对齐的高对比「暖象牙白 + 琥珀红铜」透明文件夹图标。
- 提供 `build_widget.sh`、`apply_theme.py`（通过 `System Events` 全 Space 切换壁纸）与 `restore_desktop.py`（只移动、绝不删除用户文件）。
