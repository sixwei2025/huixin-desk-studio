import AppKit
import Foundation

// MARK: - User Configuration Model
struct QuickAction: Codable {
    let label: String
    let appPath: String?
    let url: String?
}

struct Whispers: Codable {
    let morning: String
    let afternoon: String
    let evening: String
    let lateNight: String
}

struct PopupText: Codable {
    let title: String
    let body: String
    let button: String
}

struct WidgetConfig: Codable {
    let title: String
    let serviceCheckUrl: String
    let serviceLabel: String
    let quickActions: [QuickAction]
    let whispers: Whispers
    let easterEgg: PopupText
    let completionNote: PopupText

    static let defaultConfig = WidgetConfig(
        title: "今日作战台",
        serviceCheckUrl: "",
        serviceLabel: "本地服务",
        quickActions: [
            QuickAction(label: "访达", appPath: "/System/Library/CoreServices/Finder.app", url: nil),
            QuickAction(label: "终端", appPath: "/System/Applications/Utilities/Terminal.app", url: nil),
            QuickAction(label: "浏览器", appPath: nil, url: "https://github.com/sixwei2025/huixin-desk-studio")
        ],
        whispers: Whispers(
            morning: "早安，先干今天最重的那一件事 · 点我",
            afternoon: "点那轮落日，留 25 分钟只干一件事 · 点我",
            evening: "收尾前，把明天的第一步写下来 · 点我",
            lateNight: "夜深了，今晚先合上电脑歇一会儿 · 点我"
        ),
        easterEgg: PopupText(
            title: "致正在努力的你",
            body: "不需要每天都跑得飞快，\n把桌面收拾干净，把今天这一件事做完，\n就已经很棒了。\n\n灵感致敬：AFangTeam / FangDesk2027",
            button: "收下啦"
        ),
        completionNote: PopupText(
            title: "这一轮专注收工",
            body: "喝口水，起来活动一下肩颈。\n下一步，稳稳往前推就行。",
            button: "好的"
        )
    )

    static func load() -> WidgetConfig {
        let cfgPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/huixin-desk-studio/config.json")
        guard let data = try? Data(contentsOf: cfgPath),
              let decoded = try? JSONDecoder().decode(WidgetConfig.self, from: data) else {
            return .defaultConfig
        }
        return decoded
    }
}

// MARK: - Persistent Layout Store
final class LayoutStore {
    static let shared = LayoutStore()
    private let defaults = UserDefaults.standard

    func saveOrigin(_ pt: NSPoint, key: String) {
        defaults.set(pt.x, forKey: "\(key)_x")
        defaults.set(pt.y, forKey: "\(key)_y")
    }

    func loadOrigin(key: String) -> NSPoint? {
        guard defaults.object(forKey: "\(key)_x") != nil,
              defaults.object(forKey: "\(key)_y") != nil else {
            return nil
        }
        return NSPoint(
            x: defaults.double(forKey: "\(key)_x"),
            y: defaults.double(forKey: "\(key)_y")
        )
    }

    func clearAll() {
        for key in ["widget", "sun"] {
            defaults.removeObject(forKey: "\(key)_x")
            defaults.removeObject(forKey: "\(key)_y")
        }
    }
}

// MARK: - Draggable Desktop-Layer Window
final class DesktopLayerWindow: NSWindow {
    let persistKey: String

    init(contentRect: NSRect, persistKey: String) {
        self.persistKey = persistKey
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        self.isMovableByWindowBackground = true
        self.acceptsMouseMovedEvents = true
    }

    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return false }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        LayoutStore.shared.saveOrigin(self.frame.origin, key: persistKey)
    }
}

// MARK: - Interactive Horizon Sun View
final class SunView: NSView {
    var progress: CGFloat = 0.0 { didSet { needsDisplay = true } }
    var isRunning: Bool = false { didSet { needsDisplay = true } }
    var remainingText: String = "" { didSet { needsDisplay = true } }
    var isHovered: Bool = false { didSet { needsDisplay = true } }
    var onClick: (() -> Void)?
    var onDurationPick: ((Int) -> Void)?
    var onReset: (() -> Void)?

    private var mouseDownPoint: NSPoint?
    private var trackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let ta = trackingArea { removeTrackingArea(ta) }
        let ta = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(ta)
        trackingArea = ta
    }

    override func mouseEntered(with event: NSEvent) { isHovered = true }
    override func mouseExited(with event: NSEvent) { isHovered = false }

    override func mouseDown(with event: NSEvent) {
        mouseDownPoint = NSEvent.mouseLocation
        super.mouseDown(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        let up = NSEvent.mouseLocation
        if let down = mouseDownPoint {
            let dx = abs(up.x - down.x)
            let dy = abs(up.y - down.y)
            if dx < 4 && dy < 4 {
                onClick?()
            } else if let win = window as? DesktopLayerWindow {
                LayoutStore.shared.saveOrigin(win.frame.origin, key: win.persistKey)
            }
        }
        mouseDownPoint = nil
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let m = NSMenu()
        m.addItem(withTitle: isRunning ? "暂停专注" : "开始专注", action: #selector(toggleAction), keyEquivalent: "").target = self
        m.addItem(NSMenuItem.separator())
        for min in [15, 25, 45] {
            let item = NSMenuItem(title: "设为 \(min) 分钟", action: #selector(pickDuration(_:)), keyEquivalent: "")
            item.tag = min
            item.target = self
            m.addItem(item)
        }
        m.addItem(NSMenuItem.separator())
        m.addItem(withTitle: "重置太阳", action: #selector(resetAction), keyEquivalent: "").target = self
        return m
    }

    @objc private func toggleAction() { onClick?() }
    @objc private func pickDuration(_ sender: NSMenuItem) { onDurationPick?(sender.tag) }
    @objc private func resetAction() { onReset?() }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill()

        let ctx = NSGraphicsContext.current!.cgContext
        let center = NSPoint(x: bounds.midX, y: bounds.midY)
        let driftY = -progress * 10.0
        let sunCenter = CGPoint(x: center.x, y: center.y + driftY)
        let radius: CGFloat = isHovered ? 38.0 : 35.0
        let cs = CGColorSpaceCreateDeviceRGB()

        let glowColors = [
            NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.45, alpha: isRunning ? 0.36 : (isHovered ? 0.32 : 0.24)).cgColor,
            NSColor(calibratedRed: 0.96, green: 0.56, blue: 0.28, alpha: 0.09).cgColor,
            NSColor(calibratedRed: 0.96, green: 0.56, blue: 0.28, alpha: 0.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.55, 1.0]) {
            ctx.drawRadialGradient(
                grad,
                startCenter: sunCenter,
                startRadius: radius * 0.4,
                endCenter: sunCenter,
                endRadius: 72.0,
                options: [.drawsAfterEndLocation]
            )
        }

        let topCol = NSColor(calibratedRed: 1.0, green: 0.93 - progress * 0.14, blue: 0.76 - progress * 0.22, alpha: 0.96).cgColor
        let botCol = NSColor(calibratedRed: 0.95, green: 0.64 - progress * 0.12, blue: 0.36 - progress * 0.12, alpha: 0.94).cgColor
        if let coreGrad = CGGradient(colorsSpace: cs, colors: [topCol, botCol] as CFArray, locations: [0.0, 1.0]) {
            ctx.saveGState()
            let disc = CGPath(ellipseIn: CGRect(x: sunCenter.x - radius, y: sunCenter.y - radius, width: radius * 2, height: radius * 2), transform: nil)
            ctx.addPath(disc)
            ctx.clip()
            ctx.drawLinearGradient(
                coreGrad,
                start: CGPoint(x: sunCenter.x, y: sunCenter.y + radius),
                end: CGPoint(x: sunCenter.x, y: sunCenter.y - radius),
                options: []
            )
            ctx.restoreGState()
        }

        if progress > 0.001 && progress < 0.999 {
            ctx.saveGState()
            ctx.setStrokeColor(NSColor(calibratedRed: 1.0, green: 0.95, blue: 0.84, alpha: 0.85).cgColor)
            ctx.setLineWidth(2.4)
            ctx.setLineCap(.round)
            let startAngle: CGFloat = .pi / 2
            let endAngle: CGFloat = startAngle - (2 * .pi * (1.0 - progress))
            ctx.addArc(center: sunCenter, radius: radius + 6, startAngle: startAngle, endAngle: endAngle, clockwise: true)
            ctx.strokePath()
            ctx.restoreGState()
        }

        let label = !remainingText.isEmpty ? remainingText : (isHovered ? "专注" : "")
        if !label.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: remainingText.isEmpty ? 12 : 13, weight: .semibold),
                .foregroundColor: NSColor(calibratedRed: 0.24, green: 0.14, blue: 0.06, alpha: 0.92)
            ]
            let size = (label as NSString).size(withAttributes: attrs)
            let pt = NSPoint(x: sunCenter.x - size.width / 2, y: sunCenter.y - size.height / 2)
            (label as NSString).draw(at: pt, withAttributes: attrs)
        }
    }
}

// MARK: - App Delegate
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var config: WidgetConfig = .load()
    private var appLogo: NSImage?

    private var widgetWindow: DesktopLayerWindow!
    private var sunWindow: DesktopLayerWindow!
    private var sunView: SunView!
    private var statusItem: NSStatusItem!
    private var statusMenu: NSMenu!

    private var clockLabel: NSTextField!
    private var dateLabel: NSTextField!
    private var serviceDot: NSView!
    private var serviceText: NSTextField!
    private var focusBtn: NSButton!
    private var whisperBtn: NSButton!

    private var clockTimer: Timer?
    private var healthTimer: Timer?
    private var focusTimer: Timer?

    private var totalSeconds: Int = 25 * 60
    private var remainingSeconds: Int = 25 * 60
    private var isFocusing: Bool = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if let icnsURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let img = NSImage(contentsOf: icnsURL) {
            appLogo = img
            NSApp.applicationIconImage = img
        }
        buildWidgetWindow()
        buildSunWindow()
        buildStatusBar()

        updateClock()
        updateWhisper()
        checkLocalService()

        clockTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateClock()
        }
        healthTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.checkLocalService()
            self?.updateWhisper()
        }

        widgetWindow.orderFrontRegardless()
        sunWindow.orderFrontRegardless()
    }

    private func defaultWidgetOrigin() -> NSPoint {
        guard let screen = NSScreen.main else { return NSPoint(x: 1140, y: 650) }
        let sf = screen.visibleFrame
        return NSPoint(x: sf.maxX - 284 - 36, y: sf.maxY - 246 - 30)
    }

    private func defaultSunOrigin() -> NSPoint {
        guard let screen = NSScreen.main else { return NSPoint(x: 660, y: 420) }
        let sf = screen.frame
        return NSPoint(x: sf.midX - 75, y: sf.height * 0.43 - 75)
    }

    private func buildWidgetWindow() {
        let size = NSSize(width: 284, height: 246)
        let origin = LayoutStore.shared.loadOrigin(key: "widget") ?? defaultWidgetOrigin()
        widgetWindow = DesktopLayerWindow(contentRect: NSRect(origin: origin, size: size), persistKey: "widget")

        let blur = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        blur.appearance = NSAppearance(named: .darkAqua)
        blur.material = .popover
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 20
        blur.layer?.masksToBounds = true
        blur.layer?.borderWidth = 1.1
        blur.layer?.borderColor = NSColor(calibratedRed: 0.96, green: 0.82, blue: 0.58, alpha: 0.40).cgColor
        blur.layer?.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.09, blue: 0.13, alpha: 0.72).cgColor

        let title = NSTextField(labelWithString: config.title)
        title.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        title.textColor = NSColor(calibratedRed: 0.96, green: 0.90, blue: 0.78, alpha: 0.96)
        title.frame = NSRect(x: 18, y: 208, width: 160, height: 20)
        blur.addSubview(title)

        serviceDot = NSView(frame: NSRect(x: 192, y: 214, width: 7, height: 7))
        serviceDot.wantsLayer = true
        serviceDot.layer?.cornerRadius = 3.5
        serviceDot.layer?.backgroundColor = NSColor.systemTeal.cgColor
        blur.addSubview(serviceDot)

        serviceText = NSTextField(labelWithString: "离线就绪")
        serviceText.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        serviceText.textColor = NSColor(calibratedWhite: 0.88, alpha: 0.86)
        serviceText.alignment = .right
        serviceText.frame = NSRect(x: 202, y: 209, width: 64, height: 17)
        blur.addSubview(serviceText)

        if config.serviceCheckUrl.isEmpty {
            serviceDot.isHidden = true
            serviceText.stringValue = "离线运行"
        }

        clockLabel = NSTextField(labelWithString: "00:00")
        clockLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 40, weight: .light)
        clockLabel.textColor = NSColor(calibratedRed: 0.98, green: 0.96, blue: 0.92, alpha: 0.98)
        clockLabel.frame = NSRect(x: 16, y: 152, width: 165, height: 48)
        blur.addSubview(clockLabel)

        dateLabel = NSTextField(labelWithString: "")
        dateLabel.font = NSFont.systemFont(ofSize: 12, weight: .regular)
        dateLabel.textColor = NSColor(calibratedRed: 0.90, green: 0.84, blue: 0.72, alpha: 0.88)
        dateLabel.alignment = .right
        dateLabel.frame = NSRect(x: 165, y: 164, width: 101, height: 20)
        blur.addSubview(dateLabel)

        let div = NSView(frame: NSRect(x: 18, y: 142, width: 248, height: 1))
        div.wantsLayer = true
        div.layer?.backgroundColor = NSColor(calibratedRed: 0.95, green: 0.85, blue: 0.65, alpha: 0.18).cgColor
        blur.addSubview(div)

        let frames = [
            NSRect(x: 18, y: 96, width: 120, height: 34),
            NSRect(x: 146, y: 96, width: 120, height: 34),
            NSRect(x: 18, y: 54, width: 120, height: 34),
        ]
        for (idx, frame) in frames.enumerated() {
            guard idx < config.quickActions.count else { break }
            let btn = makeActionButton(config.quickActions[idx].label, frame: frame, action: #selector(triggerQuickAction(_:)))
            btn.tag = idx
            blur.addSubview(btn)
        }
        focusBtn = makeActionButton("开始专注", frame: NSRect(x: 146, y: 54, width: 120, height: 34), action: #selector(toggleFocus), accent: true)
        blur.addSubview(focusBtn)

        whisperBtn = NSButton(frame: NSRect(x: 16, y: 14, width: 252, height: 28))
        whisperBtn.isBordered = false
        whisperBtn.title = ""
        whisperBtn.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        whisperBtn.contentTintColor = NSColor(calibratedRed: 0.94, green: 0.84, blue: 0.64, alpha: 0.82)
        whisperBtn.alignment = .center
        whisperBtn.target = self
        whisperBtn.action = #selector(showEasterEgg)
        blur.addSubview(whisperBtn)

        widgetWindow.contentView = blur
    }

    private func makeActionButton(_ title: String, frame: NSRect, action: Selector, accent: Bool = false) -> NSButton {
        let btn = NSButton(frame: frame)
        btn.title = title
        btn.isBordered = false
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 10
        btn.layer?.borderWidth = 0.9
        if accent {
            btn.layer?.backgroundColor = NSColor(calibratedRed: 0.90, green: 0.60, blue: 0.26, alpha: 0.42).cgColor
            btn.layer?.borderColor = NSColor(calibratedRed: 1.0, green: 0.82, blue: 0.50, alpha: 0.78).cgColor
            btn.contentTintColor = NSColor(calibratedRed: 1.0, green: 0.96, blue: 0.86, alpha: 1.0)
        } else {
            btn.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor
            btn.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor
            btn.contentTintColor = NSColor(calibratedRed: 0.97, green: 0.96, blue: 0.93, alpha: 0.98)
        }
        btn.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        btn.target = self
        btn.action = action
        return btn
    }

    private func buildSunWindow() {
        let size = NSSize(width: 150, height: 150)
        let origin = LayoutStore.shared.loadOrigin(key: "sun") ?? defaultSunOrigin()
        sunWindow = DesktopLayerWindow(contentRect: NSRect(origin: origin, size: size), persistKey: "sun")
        sunView = SunView(frame: NSRect(origin: .zero, size: size))
        sunView.onClick = { [weak self] in self?.toggleFocus() }
        sunView.onDurationPick = { [weak self] minutes in self?.setFocusDuration(minutes: minutes) }
        sunView.onReset = { [weak self] in self?.resetFocus() }
        sunWindow.contentView = sunView
    }

    private func buildStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            if let img = NSImage(systemSymbolName: "sun.horizon.fill", accessibilityDescription: "HuixinDeskWidget") {
                img.isTemplate = true
                btn.image = img
            } else {
                btn.title = "☀"
            }
            btn.toolTip = "左键弹出 / 隐藏桌面组件 · 右键菜单"
            btn.target = self
            btn.action = #selector(handleStatusBarClick(_:))
            btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        let menu = NSMenu()
        menu.addItem(withTitle: "显示 / 隐藏桌面组件", action: #selector(toggleVisibility), keyEquivalent: "").target = self
        menu.addItem(withTitle: "放回桌面壁纸层", action: #selector(sendToDesktopLayer), keyEquivalent: "").target = self
        menu.addItem(withTitle: "重置组件位置", action: #selector(resetPositions), keyEquivalent: "").target = self
        menu.addItem(withTitle: "打开彩蛋寄语", action: #selector(showEasterEgg), keyEquivalent: "").target = self
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "退出桌面组件", action: #selector(quitApp), keyEquivalent: "q").target = self
        statusMenu = menu
        // 不直接绑定 statusItem.menu，避免左键点击先弹菜单多点一次
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || (event.type == .leftMouseUp && event.modifierFlags.contains(.control)) {
            statusItem.menu = statusMenu
            sender.performClick(nil)
            statusItem.menu = nil
            return
        }
        toggleVisibility()
    }

    private func updateClock() {
        let now = Date()
        let tf = DateFormatter()
        tf.dateFormat = "HH:mm"
        clockLabel.stringValue = tf.string(from: now)

        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.dateFormat = "M月d日 E"
        dateLabel.stringValue = df.string(from: now)
    }

    private func updateWhisper() {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 23 || hour < 6 {
            whisperBtn.title = config.whispers.lateNight
        } else if hour >= 18 && hour < 23 {
            whisperBtn.title = config.whispers.evening
        } else if hour >= 6 && hour < 12 {
            whisperBtn.title = config.whispers.morning
        } else {
            whisperBtn.title = config.whispers.afternoon
        }
    }

    private func checkLocalService() {
        guard !config.serviceCheckUrl.isEmpty,
              let url = URL(string: config.serviceCheckUrl) else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.5
        URLSession.shared.dataTask(with: req) { [weak self] _, resp, _ in
            let ok = (resp as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.serviceDot.isHidden = false
                self.serviceDot.layer?.backgroundColor = (ok ? NSColor.systemGreen : NSColor.systemOrange).cgColor
                self.serviceText.stringValue = ok ? "在线" : "未启动"
            }
        }.resume()
    }

    @objc private func triggerQuickAction(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < config.quickActions.count else { return }
        let action = config.quickActions[idx]
        if let appPath = action.appPath, !appPath.isEmpty {
            let url = URL(fileURLWithPath: appPath)
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
        } else if let urlStr = action.url, let url = URL(string: urlStr) {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func toggleFocus() {
        if isFocusing {
            isFocusing = false
            focusTimer?.invalidate()
            focusTimer = nil
            sunView.isRunning = false
            focusBtn.title = "继续专注"
        } else {
            if remainingSeconds <= 0 { remainingSeconds = totalSeconds }
            isFocusing = true
            sunView.isRunning = true
            focusBtn.title = "暂停专注"
            updateSunDisplay()
            focusTimer?.invalidate()
            focusTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.tickFocus()
            }
        }
    }

    private func setFocusDuration(minutes: Int) {
        totalSeconds = minutes * 60
        remainingSeconds = totalSeconds
        isFocusing = false
        focusTimer?.invalidate()
        focusTimer = nil
        sunView.isRunning = false
        sunView.progress = 0.0
        sunView.remainingText = "\(minutes):00"
        focusBtn.title = "开始专注"
    }

    private func resetFocus() {
        setFocusDuration(minutes: max(1, totalSeconds / 60))
        sunView.remainingText = ""
    }

    private func tickFocus() {
        remainingSeconds -= 1
        if remainingSeconds <= 0 {
            remainingSeconds = 0
            isFocusing = false
            focusTimer?.invalidate()
            focusTimer = nil
            sunView.isRunning = false
            sunView.progress = 1.0
            sunView.remainingText = "完成"
            focusBtn.title = "再来一轮"
            NSSound(named: "Glass")?.play()
            showCompletionNote()
            return
        }
        updateSunDisplay()
    }

    private func updateSunDisplay() {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        sunView.remainingText = String(format: "%02d:%02d", m, s)
        sunView.progress = CGFloat(totalSeconds - remainingSeconds) / CGFloat(max(1, totalSeconds))
    }

    private func showCompletionNote() {
        let alert = NSAlert()
        alert.icon = appLogo
        alert.messageText = config.completionNote.title
        alert.informativeText = config.completionNote.body
        alert.addButton(withTitle: config.completionNote.button)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func showEasterEgg() {
        let alert = NSAlert()
        alert.icon = appLogo
        alert.messageText = config.easterEgg.title
        alert.informativeText = config.easterEgg.body
        alert.addButton(withTitle: config.easterEgg.button)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func toggleVisibility() {
        let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        if !widgetWindow.isVisible {
            // 当前隐藏：直接弹出到最前，避免被当前应用窗口挡住
            widgetWindow.level = .floating
            sunWindow.level = .floating
            widgetWindow.orderFrontRegardless()
            sunWindow.orderFrontRegardless()
            NSApp.activate(ignoringOtherApps: true)
        } else if widgetWindow.level == desktopLevel {
            // 当前可见但压在桌面层（被窗口挡住）：点小太阳直接浮出到最前
            widgetWindow.level = .floating
            sunWindow.level = .floating
            widgetWindow.orderFrontRegardless()
            sunWindow.orderFrontRegardless()
            NSApp.activate(ignoringOtherApps: true)
        } else {
            // 当前已浮出在最前：再点一次收起隐藏
            widgetWindow.orderOut(nil)
            sunWindow.orderOut(nil)
        }
    }

    @objc private func sendToDesktopLayer() {
        let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        widgetWindow.level = desktopLevel
        sunWindow.level = desktopLevel
        widgetWindow.orderFrontRegardless()
        sunWindow.orderFrontRegardless()
    }

    @objc private func resetPositions() {
        LayoutStore.shared.clearAll()
        widgetWindow.setFrameOrigin(defaultWidgetOrigin())
        sunWindow.setFrameOrigin(defaultSunOrigin())
        widgetWindow.orderFrontRegardless()
        sunWindow.orderFrontRegardless()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
