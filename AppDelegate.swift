//
//  AppDelegate.swift
//  WinDock
//
//  Windows 작업표시줄처럼 동작하는 macOS Dock 메뉴바 앱.
//  Dock 아이콘 재클릭으로 앱을 가리기/최소화 토글하고,
//  앱 전환 시 직전 앱을 자동으로 숨길 수 있다.
//

import Cocoa
import ApplicationServices
import Sparkle
import ServiceManagement

// UI 문자열을 언어별로 고른다. 기본은 시스템 언어(영·한·일·중)를 따르되,
// 설정 창에서 명시적으로 고른 언어가 있으면 그걸 우선한다(UserDefaults "language").
// swiftc 단일 파일 빌드라 .strings 번들 대신 코드 내 테이블을 쓴다.
enum L10n {
    static let prefKey = "language"   // "system"(기본)/"ko"/"en"/"ja"/"zh"

    // 설정에서 바꾸면 즉시 반영되도록 매번 계산한다(상수 캐시 X).
    static var lang: String {
        let pref = UserDefaults.standard.string(forKey: prefKey) ?? "system"
        if pref != "system" { return pref }
        let sys = (Locale.preferredLanguages.first ?? "en").lowercased()
        if sys.hasPrefix("ko") { return "ko" }
        if sys.hasPrefix("ja") { return "ja" }
        if sys.hasPrefix("zh") { return "zh" }
        return "en"
    }

    static func t(_ key: String) -> String {
        let entry = table[key]
        return entry?[lang] ?? entry?["en"] ?? key
    }

    private static let table: [String: [String: String]] = [
        "disable": ["en": "Disable", "ko": "비활성화", "ja": "無効にする", "zh": "禁用"],
        "enable": ["en": "Enable", "ko": "활성화", "ja": "有効にする", "zh": "启用"],
        "autoHideSwitch": [
            "en": "Auto-hide previous app on switch",
            "ko": "앱 전환 시 이전 앱 자동 숨김",
            "ja": "アプリ切り替え時に前のアプリを自動で隠す",
            "zh": "切换应用时自动隐藏上一个应用"],
        "hideReclick": [
            "en": "Hide on re-click of same app",
            "ko": "같은 앱 재클릭 시 숨김",
            "ja": "同じアプリの再クリックで隠す",
            "zh": "再次点击同一应用时隐藏"],
        "minimizeMode": [
            "en": "Hide method: Minimize (into Dock)",
            "ko": "숨김 방식: 최소화(Dock으로)",
            "ja": "隠す方法：最小化（Dockへ）",
            "zh": "隐藏方式：最小化（到 Dock）"],
        "minimizeTooltip": [
            "en": "When on, minimizes windows into the Dock instead of hiding (⌘H) — Windows taskbar style",
            "ko": "켜면 가리기(⌘H) 대신 창을 Dock으로 최소화합니다 (Windows 작업표시줄 방식)",
            "ja": "オンにすると、隠す（⌘H）代わりにウインドウをDockに最小化します（Windowsのタスクバー方式）",
            "zh": "开启后，将窗口最小化到 Dock，而不是隐藏（⌘H）——Windows 任务栏方式"],
        "loginItem": [
            "en": "Start WinDock at login", "ko": "로그인 시 WinDock 자동 실행",
            "ja": "ログイン時にWinDockを起動", "zh": "登录时启动 WinDock"],
        "loginAskTitle": [
            "en": "Start WinDock when you log in?",
            "ko": "로그인할 때 WinDock을 자동으로 실행할까요?",
            "ja": "ログイン時にWinDockを自動で起動しますか？",
            "zh": "登录时自动启动 WinDock 吗？"],
        "loginAskBody": [
            "en": "WinDock runs in the menu bar. You can change this later in WinDock Settings.",
            "ko": "WinDock은 메뉴 막대에서 실행됩니다. 나중에 WinDock 설정에서 바꿀 수 있습니다.",
            "ja": "WinDockはメニューバーで動作します。あとでWinDockの設定で変更できます。",
            "zh": "WinDock 在菜单栏中运行。您之后可以在 WinDock 设置中更改。"],
        "loginAskYes": [
            "en": "Start at Login", "ko": "자동 실행", "ja": "ログイン時に起動", "zh": "登录时启动"],
        "loginError": [
            "en": "WinDock could not change its login item.",
            "ko": "로그인 항목을 변경할 수 없습니다.",
            "ja": "ログイン項目を変更できませんでした。",
            "zh": "无法更改登录项。"],
        "quit": ["en": "Quit", "ko": "종료", "ja": "終了", "zh": "退出"],
        "dockSettingTitle": [
            "en": "Dock setting change needed",
            "ko": "Dock 설정 변경이 필요합니다",
            "ja": "Dockの設定変更が必要です",
            "zh": "需要更改 Dock 设置"],
        "dockSettingBody": [
            "en": "For Minimize to behave like the Windows taskbar, macOS's “Minimize windows into application icon” must be on. (Otherwise minimized windows pile up on the right side of the Dock instead of the app icon.)\n\nTurn it on now? The Dock will restart briefly.",
            "ko": "'최소화' 방식이 Windows 작업표시줄처럼 동작하려면 macOS의\n'윈도우를 응용 프로그램 아이콘으로 최소화' 설정이 켜져 있어야 합니다.\n(꺼져 있으면 최소화한 창이 앱 아이콘이 아닌 Dock 오른쪽에 따로 쌓입니다.)\n\n지금 켤까요? Dock이 잠깐 재시작됩니다.",
            "ja": "「最小化」をWindowsのタスクバーのように動作させるには、macOSの\n「ウインドウをアプリケーションアイコンにしまう」設定をオンにする必要があります。\n（オフの場合、最小化したウインドウがアプリアイコンではなくDockの右側に溜まります。）\n\n今すぐオンにしますか？Dockが一時的に再起動します。",
            "zh": "若要让“最小化”像 Windows 任务栏一样工作，需要开启 macOS 的\n“将窗口最小化至应用程序图标”设置。\n（否则最小化的窗口会堆积在 Dock 右侧，而非应用图标处。）\n\n现在开启吗？Dock 将短暂重启。"],
        "turnOn": ["en": "Turn On", "ko": "켜기", "ja": "オンにする", "zh": "开启"],
        "later": ["en": "Later", "ko": "나중에", "ja": "後で", "zh": "稍后"],
        "permNeededTitle": [
            "en": "Allow WinDock to see Dock clicks",
            "ko": "WinDock이 Dock 클릭을 감지하도록 허용하세요",
            "ja": "WinDockにDockのクリックの検知を許可してください",
            "zh": "允许 WinDock 检测 Dock 点击"],
        "permBody": [
            "en": "WinDock uses Accessibility to notice when you click the Dock icon of the app in front, and to hide that app. It does not record your screen or read your data.",
            "ko": "WinDock은 손쉬운 사용 권한으로 앞에 있는 앱의 Dock 아이콘 클릭을 감지하고 그 앱을 숨깁니다. 화면을 녹화하거나 데이터를 읽지 않습니다.",
            "ja": "WinDockはアクセシビリティを使って、前面のアプリのDockアイコンのクリックを検知し、そのアプリを隠します。画面の録画やデータの読み取りは行いません。",
            "zh": "WinDock 使用辅助功能来检测您点击前台应用的 Dock 图标，并隐藏该应用。它不会录制屏幕或读取您的数据。"],
        "permSteps": [
            "en": "1.  Click Open Privacy & Security.\n2.  Turn on WinDock in the Accessibility list.\n3.  Come back here. This window updates by itself.",
            "ko": "1.  '개인정보 보호 및 보안 열기'를 클릭합니다.\n2.  손쉬운 사용 목록에서 WinDock을 켭니다.\n3.  이 창으로 돌아오세요. 창이 자동으로 업데이트됩니다.",
            "ja": "1.  「プライバシーとセキュリティを開く」をクリックします。\n2.  アクセシビリティの一覧でWinDockをオンにします。\n3.  この画面に戻ってください。自動的に更新されます。",
            "zh": "1.  点击“打开隐私与安全性”。\n2.  在辅助功能列表中开启 WinDock。\n3.  回到此窗口，它会自动更新。"],
        "permOpen": [
            "en": "Open Privacy & Security…", "ko": "개인정보 보호 및 보안 열기…",
            "ja": "プライバシーとセキュリティを開く…", "zh": "打开隐私与安全性…"],
        "permAllowed": [
            "en": "Accessibility: Allowed", "ko": "손쉬운 사용: 허용됨",
            "ja": "アクセシビリティ：許可済み", "zh": "辅助功能：已允许"],
        "permNotAllowed": [
            "en": "Accessibility: Not allowed", "ko": "손쉬운 사용: 허용 안 됨",
            "ja": "アクセシビリティ：未許可", "zh": "辅助功能：未允许"],
        "permChecking": [
            "en": "Checking automatically…", "ko": "자동으로 확인 중…",
            "ja": "自動で確認中…", "zh": "正在自动检查…"],
        "permReadyTitle": [
            "en": "WinDock is ready", "ko": "WinDock 준비 완료",
            "ja": "WinDockの準備ができました", "zh": "WinDock 已就绪"],
        "permReadyBody": [
            "en": "Click the Dock icon of the app in front to hide it. You can close this window.",
            "ko": "앞에 있는 앱의 Dock 아이콘을 클릭하면 앱이 숨겨집니다. 이 창은 닫아도 됩니다.",
            "ja": "前面のアプリのDockアイコンをクリックすると隠れます。このウインドウは閉じてかまいません。",
            "zh": "点击前台应用的 Dock 图标即可隐藏它。您可以关闭此窗口。"],
        "permMenu": [
            "en": "Accessibility Permission…", "ko": "손쉬운 사용 권한…",
            "ja": "アクセシビリティ権限…", "zh": "辅助功能权限…"],
        "permOpenShort": [
            "en": "Open Settings…", "ko": "설정 열기…", "ja": "設定を開く…", "zh": "打开设置…"],
        "done": ["en": "Done", "ko": "완료", "ja": "完了", "zh": "完成"],
        "settingsMenu": ["en": "Settings…", "ko": "설정…", "ja": "設定…", "zh": "设置…"],
        "checkUpdates": [
            "en": "Check for Updates…", "ko": "업데이트 확인…",
            "ja": "アップデートを確認…", "zh": "检查更新…"],
        "settingsTitle": [
            "en": "WinDock Settings", "ko": "WinDock 설정",
            "ja": "WinDock 設定", "zh": "WinDock 设置"],
        "language": ["en": "Language", "ko": "언어", "ja": "言語", "zh": "语言"],
        "debugLog": [
            "en": "Write debug log (for troubleshooting)",
            "ko": "디버그 로그 기록 (문제 해결용)",
            "ja": "デバッグログを記録（トラブルシューティング用）",
            "zh": "写入调试日志（用于排查问题）"],
        "showLog": [
            "en": "Show Log in Finder", "ko": "Finder에서 로그 보기",
            "ja": "Finderでログを表示", "zh": "在访达中显示日志"],
        "neverHide": [
            "en": "Never auto-hide:", "ko": "자동 숨김 제외:",
            "ja": "自動で隠さないアプリ：", "zh": "不自动隐藏："],
        "neverHideNone": ["en": "No apps", "ko": "없음", "ja": "なし", "zh": "无"],
        "neverHideTip": [
            "en": "Apps in this list stay visible when you switch to another app. Clicking their Dock icon still hides them.",
            "ko": "이 목록의 앱은 다른 앱으로 전환해도 숨겨지지 않습니다. Dock 아이콘을 클릭하면 숨길 수 있습니다.",
            "ja": "この一覧のアプリは、他のアプリに切り替えても隠れません。Dockアイコンをクリックすると隠せます。",
            "zh": "此列表中的应用在切换到其他应用时不会被隐藏。点击其 Dock 图标仍可隐藏。"],
        "add": ["en": "Add…", "ko": "추가…", "ja": "追加…", "zh": "添加…"],
        "remove": ["en": "Remove…", "ko": "제거…", "ja": "削除…", "zh": "移除…"],
        "languageSystem": [
            "en": "System default", "ko": "시스템 따름",
            "ja": "システムに従う", "zh": "跟随系统"],
    ]
}

class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Properties

    private var statusItem: NSStatusItem!
    private var prefsWindow: NSWindow?
    private var updaterController: SPUStandardUpdaterController!
    private var isEnabled: Bool = true
    private var hideOnSwitch: Bool = true   // 앱 전환 시 이전 앱 숨김
    private var hideOnReClick: Bool = true  // 같은 앱 재활성화 시 숨김
    private var useMinimize: Bool = false   // 숨김 방식: false=가리기(hide), true=최소화(minimize)
    private var debugLog: Bool = false      // off by default: the log records app names
    private var neverAutoHide: [String] = [] // bundle IDs that auto-hide on switch skips

    private var lastActiveApp: NSRunningApplication?
    private var globalMouseMonitor: Any?
    private var permWindow: NSWindow?
    private var permTimer: Timer?
    private var axTrusted = false
    private var logWriteCount = 0

    // 자기 자신과 시스템 앱은 절대 숨기지 않음
    private let excludedBundleIDs: Set<String> = [
        "com.apple.dock",
        "com.apple.systemuiserver",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui",
        "com.apple.WindowManager",
        "com.apple.loginwindow"
    ]

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 메뉴바 전용 앱 (Dock 아이콘 숨김)
        NSApp.setActivationPolicy(.accessory)

        // Sparkle 자동 업데이트 — appcast(SUFeedURL)를 주기적으로 확인.
        updaterController = SPUStandardUpdaterController(startingUpdater: true,
                                                        updaterDelegate: nil,
                                                        userDriverDelegate: nil)

        setupStatusItem()
        loadPreferences()
        checkAccessibilityPermission()
        startObserving()
        askLaunchAtLoginOnce()
    }

    // MARK: - Launch at login (SMAppService, macOS 13+)

    private var launchAtLoginOn: Bool {
        // .requiresApproval: registered, waiting for the user in Login Items.
        [.enabled, .requiresApproval].contains(SMAppService.mainApp.status)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            log("launch at login -> \(on), status=\(SMAppService.mainApp.status.rawValue)")
            if on && SMAppService.mainApp.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            }
        } catch {
            log("launch at login error: \(error)")
            let alert = NSAlert()
            alert.messageText = L10n.t("loginError")
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    // Ask once, on the first launch that has Accessibility permission (so it never
    // stacks on top of the permission prompt). After that it is a normal setting.
    private func askLaunchAtLoginOnce() {
        let key = "askedLaunchAtLogin"
        guard !UserDefaults.standard.bool(forKey: key), AXIsProcessTrusted() else { return }
        UserDefaults.standard.set(true, forKey: key)
        guard !launchAtLoginOn else { return }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L10n.t("loginAskTitle")
        alert.informativeText = L10n.t("loginAskBody")
        alert.addButton(withTitle: L10n.t("loginAskYes"))
        alert.addButton(withTitle: L10n.t("later"))
        if alert.runModal() == .alertFirstButtonReturn { setLaunchAtLogin(true) }
    }

    // MARK: - Accessibility permission

    private func checkAccessibilityPermission() {
        axTrusted = AXIsProcessTrusted()
        log("accessibility trusted: \(axTrusted)")
        if !axTrusted { showPermissionWindow() }
        // There is no notification for this permission, so poll. AXIsProcessTrusted
        // is a cheap local check; the tolerance lets macOS batch the timer.
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in self?.pollPermission() }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        permTimer = timer
    }

    private func pollPermission() {
        let now = AXIsProcessTrusted()
        guard now != axTrusted else { return }
        axTrusted = now
        log("accessibility trusted changed: \(now)")
        // A global mouse monitor added before the permission was granted may get
        // no events, so add it again.
        if now { addMouseMonitor() }
        if permWindow?.isVisible == true { rebuildPermContent() }
        if prefsWindow?.isVisible == true { rebuildPrefsContent() }
        rebuildMenu()
    }

    // One non-modal window that explains the permission and shows its live state.
    // It replaces the old modal alert, which gave no feedback after the switch was on.
    @objc private func showPermissionWindow() {
        if permWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 300),
                             styleMask: [.titled, .closable],
                             backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.title = "WinDock"
            permWindow = w
        }
        rebuildPermContent()
        permWindow?.center()
        NSApp.activate(ignoringOtherApps: true)
        permWindow?.makeKeyAndOrderFront(nil)
    }

    private func rebuildPermContent() {
        guard let window = permWindow else { return }
        let width: CGFloat = 460, pad: CGFloat = 22
        func label(_ text: String, size: CGFloat = 13, bold: Bool = false,
                   color: NSColor = .labelColor) -> NSTextField {
            let f = NSTextField(wrappingLabelWithString: text)
            f.font = bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
            f.textColor = color
            f.preferredMaxLayoutWidth = width - pad * 2
            return f
        }
        func spacer() -> NSView {
            let v = NSView()
            v.setContentHuggingPriority(.init(1), for: .horizontal)
            return v
        }

        let status = NSStackView(views: [
            label("●", size: 15, color: axTrusted ? .systemGreen : .systemRed),
            label(L10n.t(axTrusted ? "permAllowed" : "permNotAllowed"), size: 14, bold: true),
            spacer(),
        ])
        if !axTrusted {
            status.addArrangedSubview(label(L10n.t("permChecking"), size: 11, color: .secondaryLabelColor))
        }

        var views: [NSView] = [
            label(L10n.t(axTrusted ? "permReadyTitle" : "permNeededTitle"), size: 18, bold: true),
            label(L10n.t(axTrusted ? "permReadyBody" : "permBody"), color: .secondaryLabelColor),
            status,
        ]
        let buttons: NSStackView
        if axTrusted {
            let done = NSButton(title: L10n.t("done"), target: window,
                                action: #selector(NSWindow.performClose(_:)))
            done.keyEquivalent = "\r"
            buttons = NSStackView(views: [spacer(), done])
        } else {
            views.append(label(L10n.t("permSteps")))
            let quit = NSButton(title: L10n.t("quit"), target: self, action: #selector(quitApp))
            let open = NSButton(title: L10n.t("permOpen"), target: self,
                                action: #selector(openAccessibilitySettings))
            open.keyEquivalent = "\r"
            buttons = NSStackView(views: [quit, spacer(), open])
        }
        views.append(buttons)

        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 20, left: pad, bottom: 20, right: pad)
        for v in [status, buttons] {
            v.widthAnchor.constraint(equalToConstant: width - pad * 2).isActive = true
        }
        window.contentView = stack
        window.setContentSize(NSSize(width: width, height: stack.fittingSize.height))
    }

    @objc private func openAccessibilitySettings() {
        // Apple's prompt adds WinDock to the Accessibility list, so the user only
        // has to turn the switch on. It does nothing once WinDock is in the list.
        // kAXTrustedCheckOptionPrompt is a global constant: take it unretained.
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private func screenFor(app: NSRunningApplication) -> NSScreen? {
        let element = AXUIElementCreateApplication(app.processIdentifier)
        var winRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &winRef)
        if winRef == nil {
            AXUIElementCopyAttributeValue(element, kAXMainWindowAttribute as CFString, &winRef)
        }
        if winRef == nil {
            var windowsRef: CFTypeRef?
            AXUIElementCopyAttributeValue(element, kAXWindowsAttribute as CFString, &windowsRef)
            if let windows = windowsRef as? [AXUIElement], let first = windows.first {
                winRef = first
            }
        }
        // CF casts with as! are not checked at runtime, so check the type ID.
        guard let raw = winRef, CFGetTypeID(raw) == AXUIElementGetTypeID() else { return nil }
        let window = raw as! AXUIElement   // safe: type ID checked above

        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posRef)
        AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef)
        guard let pRaw = posRef, let sRaw = sizeRef,
              CFGetTypeID(pRaw) == AXValueGetTypeID(),
              CFGetTypeID(sRaw) == AXValueGetTypeID() else { return nil }
        var p = CGPoint.zero
        var s = CGSize.zero
        // AXValueGetValue checks the value kind and returns false on a mismatch.
        guard AXValueGetValue(pRaw as! AXValue, .cgPoint, &p),
              AXValueGetValue(sRaw as! AXValue, .cgSize, &s) else { return nil }

        // AX(top-left) 윈도우 중심 → Cocoa(bottom-left)
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) else { return nil }
        let cocoaCenter = CGPoint(x: p.x + s.width / 2,
                                  y: primary.frame.maxY - (p.y + s.height / 2))
        return NSScreen.screens.first(where: { $0.frame.contains(cocoaCenter) })
    }

    private func sameScreen(_ a: NSScreen?, _ b: NSScreen?) -> Bool {
        // 모니터가 하나뿐이면 화면 구분이 무의미 — 항상 같은 화면으로 본다.
        if NSScreen.screens.count <= 1 { return true }
        guard let a = a, let b = b else { return false }
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let idA = (a.deviceDescription[key] as? NSNumber)?.uint32Value
        let idB = (b.deviceDescription[key] as? NSNumber)?.uint32Value
        return idA != nil && idA == idB
    }

    private func hideApp(_ app: NSRunningApplication) -> Bool {
        if useMinimize {
            return minimizeApp(app)
        }
        // 1차: NSRunningApplication.hide() — Apple Events (대부분 거부됨)
        // 2차: Accessibility API kAXHiddenAttribute — 권한 받으면 작동
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        let err = AXUIElementSetAttributeValue(appElement,
                                               kAXHiddenAttribute as CFString,
                                               kCFBooleanTrue)
        if err == .success { return true }
        log("  AX hide err=\(err.rawValue), fallback to NSRunningApplication.hide()")
        return app.hide()
    }

    // Windows 작업표시줄 감성 — 앱의 모든 창을 최소화(Dock으로 내림).
    // 창을 못 찾으면 hide로 폴백한다.
    private func minimizeApp(_ app: NSRunningApplication) -> Bool {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var windowsRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef) == .success,
              let windows = windowsRef as? [AXUIElement], !windows.isEmpty else {
            log("  minimize: no windows, fallback to hide")
            return app.hide()
        }
        var anySuccess = false
        for window in windows {
            let err = AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanTrue)
            if err == .success { anySuccess = true }
        }
        log("  minimize: \(windows.count) window(s), success=\(anySuccess)")
        return anySuccess
    }

    // Does the app have at least one normal window on screen right now?
    // Uses the window server, not the AX window list: some apps report hidden
    // helper windows (never minimized) or an empty list, which made a
    // "restore" click look like a "minimize" click (issue #1).
    // Window bounds and owner PID need no Screen Recording permission.
    private func hasOnScreenWindow(_ app: NSRunningApplication) -> Bool {
        guard let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                    kCGNullWindowID) as? [[String: Any]] else {
            return true   // unknown: keep the old behavior (hide)
        }
        let pid = app.processIdentifier
        return info.contains { w in
            (w[kCGWindowOwnerPID as String] as? pid_t) == pid
                && (w[kCGWindowLayer as String] as? Int) == 0
                && ((w[kCGWindowAlpha as String] as? Double) ?? 1) > 0
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        savePreferences()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    // MARK: - Status Item (메뉴바 아이콘)

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.font = NSFont.systemFont(ofSize: 15, weight: .medium)
            button.toolTip = "WinDock"
        }
        updateStatusIcon()
        rebuildMenu()
    }

    private func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        // SF Symbol(벡터) — 레티나·다크모드 자동 대응, 비트맵이 아니라 깨지지 않는다.
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        if let img = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "WinDock")?
            .withSymbolConfiguration(config) {
            img.isTemplate = true
            button.image = img
            button.title = ""
            button.alphaValue = isEnabled ? 1.0 : 0.4   // OFF는 흐리게
        } else {
            // SF Symbol을 못 쓰는 환경이면 텍스트로 폴백
            button.image = nil
            button.title = isEnabled ? "◐" : "◯"
            button.alphaValue = 1.0
        }
    }

    private func rebuildMenu() {
        let menu = NSMenu()

        let title = NSMenuItem(title: isEnabled ? "WinDock: ON" : "WinDock: OFF",
                               action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(NSMenuItem.separator())

        let toggle = NSMenuItem(title: isEnabled ? L10n.t("disable") : L10n.t("enable"),
                                action: #selector(toggleEnabled),
                                keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        menu.addItem(NSMenuItem.separator())

        if !axTrusted {
            let perm = NSMenuItem(title: "⚠︎ " + L10n.t("permMenu"),
                                  action: #selector(showPermissionWindow), keyEquivalent: "")
            perm.target = self
            menu.addItem(perm)
        }

        let settings = NSMenuItem(title: L10n.t("settingsMenu"),
                                  action: #selector(openSettings),
                                  keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let updates = NSMenuItem(title: L10n.t("checkUpdates"),
                                 action: #selector(checkForUpdates),
                                 keyEquivalent: "")
        updates.target = self
        menu.addItem(updates)

        menu.addItem(NSMenuItem.separator())

        let quit = NSMenuItem(title: L10n.t("quit"),
                              action: #selector(quitApp),
                              keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    // MARK: - Observers

    private func startObserving() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self,
                       selector: #selector(appActivated(_:)),
                       name: NSWorkspace.didActivateApplicationNotification,
                       object: nil)

        addMouseMonitor()
    }

    // Dock 재클릭 감지 — 같은 앱 아이콘 클릭은 didActivate가 안 옴
    private func addMouseMonitor() {
        if let m = globalMouseMonitor { NSEvent.removeMonitor(m) }
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown]
        ) { [weak self] _ in
            self?.handleGlobalMouseDown()
        }
    }

    private func handleGlobalMouseDown() {
        guard isEnabled, hideOnReClick else { return }

        let mouseLoc = NSEvent.mouseLocation
        // NSEvent는 주 디스플레이 bottom-left 원점, AX는 주 디스플레이 top-left 원점.
        // 뒤집기 기준은 항상 "주 디스플레이 높이"여야 함 (NSScreen.main은 활성 앱이
        // 있는 화면이라 보조 모니터일 때 변환이 어긋남 → Dock 아이콘 감지 실패).
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) else { return }
        let axPoint = CGPoint(x: mouseLoc.x, y: primary.frame.maxY - mouseLoc.y)

        let systemElement = AXUIElementCreateSystemWide()
        var elementRef: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemElement,
                                                Float(axPoint.x), Float(axPoint.y),
                                                &elementRef) == .success,
              let element = elementRef else { return }

        // Dock 아이콘인지 subrole로 식별
        var subroleRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subroleRef)
        guard let subrole = subroleRef as? String,
              subrole == "AXApplicationDockItem" else { return }

        // 재클릭 판정: "이미 frontmost인 앱의 Dock 아이콘을 눌렀는가"를 클릭 즉시 확정한다.
        // 기존 방식(0.25초 뒤 frontmost가 안 바뀌었는지 비교)은 이미 활성인 앱을 누르면
        // macOS가 didActivate를 다시 쏘면서 frontmost가 잠깐 흔들려 판정이 어긋났다
        // (카카오톡 등에서 재클릭 숨김 누락).
        //
        // 클릭한 Dock 아이콘이 가리키는 앱을 식별해 frontmost와 비교한다. VSCode처럼 Dock
        // 표시 이름("Visual Studio Code")과 localizedName("Code")이 다른 앱이 있어 이름 비교만으로는
        // 빗나가므로, 번들 경로(AXURL)를 우선 쓰고 없으면 이름으로 보조 판정한다.
        var urlRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXURLAttribute as CFString, &urlRef)
        let clickedURL = (urlRef as? URL)?.standardizedFileURL

        var titleRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleRef)
        let clickedTitle = titleRef as? String

        // isUserApp, not shouldHide: right after a click unhides an app, isHidden can
        // still read true, and the click was then ignored without a log line.
        guard let front = NSWorkspace.shared.frontmostApplication, isUserApp(front) else { return }

        let urlMatch = clickedURL != nil && clickedURL == front.bundleURL?.standardizedFileURL
        let titleMatch = clickedTitle != nil && clickedTitle == front.localizedName
        guard urlMatch || titleMatch else { return }

        // A click on the front app's icon while it shows no window means
        // "restore a minimized window" or "open a window", never "hide".
        // (Minimize leaves the app frontmost, so without this check a restore
        // click was minimized again 0.15 s later: issue #1.)
        if !hasOnScreenWindow(front) {
            log("dock click on front app with no window on screen — let macOS restore/open it")
            return
        }

        log("dock re-click on active app: \(front.localizedName ?? "?")")
        let frontPid = front.processIdentifier

        // 클릭 이벤트가 앱에 먼저 전달되도록 아주 짧게 지연한 뒤,
        // 여전히 같은 앱이 frontmost면 숨긴다.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self = self else { return }
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == frontPid else { return }
            let ok = self.hideApp(front)
            self.log("dock re-click hide returned \(ok)")
        }
    }

    @objc private func appActivated(_ notification: Notification) {
        log("activated notif received, isEnabled=\(isEnabled)")
        guard isEnabled else { return }
        guard let newApp = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                as? NSRunningApplication else {
            log("  no NSRunningApplication in userInfo")
            return
        }
        log("  new app: \(newApp.localizedName ?? "?") (\(newApp.bundleIdentifier ?? "?")) pid=\(newApp.processIdentifier)")
        log("  last app: \(lastActiveApp?.localizedName ?? "nil") pid=\(lastActiveApp?.processIdentifier ?? -1)")

        // 같은 앱이 다시 활성화된 경우(=Dock 재클릭 등)는 handleGlobalMouseDown이
        // 전담한다. 두 경로가 같이 hide를 걸면 frontmost가 흔들려 서로 판정을 깨뜨린다.
        if let last = lastActiveApp,
           last.processIdentifier == newApp.processIdentifier {
            return
        }

        // 새로 활성화된 게 실제 사용자 앱이 아니면(알림센터·제어센터 등 시스템 UI)
        // 전환으로 치지 않는다. lastActiveApp(직전 실제 앱)을 유지해야
        // 시스템 UI가 잠깐 끼어도 다음 진짜 전환에서 직전 앱이 정상 숨김된다.
        // The app just became active, so it is visible even if isHidden still reads true.
        guard isUserApp(newApp) else {
            log("  newApp not hideable (system UI?) — keep lastActiveApp")
            return
        }

        if hideOnSwitch, let last = lastActiveApp, shouldHide(last),
           !neverAutoHide.contains(last.bundleIdentifier ?? "") {
            attemptSwitchHide(last: last, newApp: newApp, retry: true)
        }

        lastActiveApp = newApp
    }

    // 전환 시 이전 앱 숨김. 새 앱이 막 떠 화면 판별(screenFor)이 nil이면 한 번
    // 지연 재시도해 윈도우가 준비된 뒤 정확히 판정한다(같은 화면일 때만 숨김).
    private func attemptSwitchHide(last: NSRunningApplication,
                                   newApp: NSRunningApplication,
                                   retry: Bool) {
        guard shouldHide(last) else { return }
        let newScreen = screenFor(app: newApp)
        let lastScreen = screenFor(app: last)

        if (newScreen == nil || lastScreen == nil), retry, NSScreen.screens.count > 1 {
            log("  screen undetermined — retry after 0.2s")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.attemptSwitchHide(last: last, newApp: newApp, retry: false)
            }
            return
        }

        let same = sameScreen(newScreen, lastScreen)
        log("  newScreen=\(newScreen?.localizedName ?? "?") lastScreen=\(lastScreen?.localizedName ?? "?") same=\(same)")
        if same {
            let ok = hideApp(last)
            log("  switch hide returned \(ok)")
        } else {
            log("  different screen — skip hide")
        }
    }

    // ~/Library/Logs/WinDock/windock.log, readable by this user only.
    // (Was /tmp/windock.log, always on and readable by every account.)
    private static let logURL = FileManager.default
        .urls(for: .libraryDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Logs/WinDock/windock.log")

    private func log(_ msg: String) {
        guard debugLog else { return }
        let url = AppDelegate.logURL
        let path = url.path
        let line = "\(Date()) \(msg)\n"
        if let data = line.data(using: .utf8) {
            if let fh = FileHandle(forWritingAtPath: path) {
                fh.seekToEndOfFile()
                fh.write(data)
                fh.closeFile()
            } else {
                try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                         withIntermediateDirectories: true,
                                                         attributes: [.posixPermissions: 0o700])
                FileManager.default.createFile(atPath: path, contents: data,
                                               attributes: [.posixPermissions: 0o600])
            }
        }
        // 100회마다 최근 500줄만 남기고 정리 — 로그 파일 무한 증가 방지
        logWriteCount += 1
        if logWriteCount >= 100 {
            logWriteCount = 0
            trimLog(path: path, keep: 500)
        }
    }

    private func trimLog(path: String, keep: Int) {
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        var lines = content.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count > keep else { return }
        lines = Array(lines.suffix(keep))
        try? lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
        // An atomic write makes a new file with default permissions: restore 0600.
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: path)
    }

    private func shouldHide(_ app: NSRunningApplication) -> Bool {
        isUserApp(app) && !app.isHidden   // 이미 숨겨진 앱은 건너뜀
    }

    // A regular app that WinDock may act on (not itself, not system UI).
    private func isUserApp(_ app: NSRunningApplication) -> Bool {
        // 자기 자신 제외
        if app.processIdentifier == NSRunningApplication.current.processIdentifier {
            return false
        }
        // 시스템 앱 제외
        if let bid = app.bundleIdentifier, excludedBundleIDs.contains(bid) {
            return false
        }
        // 일반 사용자 앱만 (.regular)
        guard app.activationPolicy == .regular else {
            return false
        }
        return true
    }

    // MARK: - Actions

    @objc private func toggleEnabled() {
        isEnabled.toggle()
        if !isEnabled {
            lastActiveApp = nil
        }
        savePreferences()
        rebuildMenu()
        updateStatusIcon()
    }

    // MARK: - Settings Window

    @objc private func openSettings() {
        if prefsWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 200),
                             styleMask: [.titled, .closable],
                             backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            prefsWindow = w
        }
        rebuildPrefsContent()
        prefsWindow?.center()
        NSApp.activate(ignoringOtherApps: true)
        prefsWindow?.makeKeyAndOrderFront(nil)
    }

    // 설정 창 내용을 매번 새로 그린다 — 언어를 바꾸면 라벨이 즉시 갱신되도록.
    private func rebuildPrefsContent() {
        guard let window = prefsWindow else { return }
        let width: CGFloat = 380, pad: CGFloat = 20, rowH: CGFloat = 24, gap: CGFloat = 14
        let rows = 10
        let height = pad * 2 + CGFloat(rows) * rowH + CGFloat(rows - 1) * gap
        let content = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))

        func checkbox(_ key: String, tag: Int, on: Bool, tooltip: String? = nil) -> NSButton {
            let b = NSButton(checkboxWithTitle: L10n.t(key), target: self,
                             action: #selector(prefCheckboxChanged(_:)))
            b.tag = tag
            b.state = on ? .on : .off
            b.toolTip = tooltip
            return b
        }

        var y = height - pad - rowH
        func addRow(_ v: NSView) {
            v.frame = NSRect(x: pad, y: y, width: width - pad * 2, height: rowH)
            content.addSubview(v)
            y -= rowH + gap
        }

        addRow(checkbox("autoHideSwitch", tag: 1, on: hideOnSwitch))
        // Never auto-hide list: part of the setting above, so indented under it and
        // disabled while that setting is off (the list is kept).
        let names = neverAutoHide.map { appName(forBundleID: $0) }
        let listLabel = NSTextField(labelWithString: L10n.t("neverHide") + " "
                                    + (names.isEmpty ? L10n.t("neverHideNone") : names.joined(separator: ", ")))
        listLabel.lineBreakMode = .byTruncatingTail
        listLabel.toolTip = L10n.t("neverHideTip")
        listLabel.textColor = hideOnSwitch ? .labelColor : .disabledControlTextColor
        addRow(listLabel)
        listLabel.frame.origin.x += 20
        listLabel.frame.size.width -= 20
        let addBtn = NSButton(title: L10n.t("add"), target: self, action: #selector(addNeverHideMenu(_:)))
        let removeBtn = NSButton(title: L10n.t("remove"), target: self, action: #selector(removeNeverHideMenu(_:)))
        addBtn.isEnabled = hideOnSwitch
        removeBtn.isEnabled = hideOnSwitch && !neverAutoHide.isEmpty
        for (i, b) in [addBtn, removeBtn].enumerated() {
            b.bezelStyle = .rounded
            b.toolTip = L10n.t("neverHideTip")
            b.frame = NSRect(x: pad + 20 + CGFloat(i) * 110, y: y - 2, width: 104, height: rowH + 4)
            content.addSubview(b)
        }
        y -= rowH + gap

        addRow(checkbox("hideReclick", tag: 2, on: hideOnReClick))
        addRow(checkbox("minimizeMode", tag: 3, on: useMinimize, tooltip: L10n.t("minimizeTooltip")))
        addRow(checkbox("debugLog", tag: 4, on: debugLog, tooltip: AppDelegate.logURL.path))
        let showLogBtn = NSButton(title: L10n.t("showLog"), target: self, action: #selector(showLogInFinder))
        showLogBtn.bezelStyle = .rounded
        showLogBtn.isEnabled = debugLog   // part of the setting above: usable only while it is on
        showLogBtn.frame = NSRect(x: pad + 20, y: y - 2, width: 200, height: rowH + 4)
        content.addSubview(showLogBtn)
        y -= rowH + gap

        // Accessibility status, live (rebuilt when the permission changes)
        let axLabel = NSTextField(labelWithString: "● ")
        axLabel.textColor = axTrusted ? .systemGreen : .systemRed
        axLabel.frame = NSRect(x: pad, y: y + 2, width: 16, height: rowH)
        content.addSubview(axLabel)
        let axText = NSTextField(labelWithString: L10n.t(axTrusted ? "permAllowed" : "permNotAllowed"))
        axText.frame = NSRect(x: pad + 16, y: y + 2, width: width - pad * 2 - 16 - 134, height: rowH)
        content.addSubview(axText)
        let axBtn = NSButton(title: L10n.t("permOpenShort"), target: self,
                             action: axTrusted ? #selector(openAccessibilitySettings) : #selector(showPermissionWindow))
        axBtn.bezelStyle = .rounded
        axBtn.frame = NSRect(x: width - pad - 130, y: y - 2, width: 130, height: rowH + 4)
        content.addSubview(axBtn)
        y -= rowH + gap

        // 언어: 라벨 + 팝업
        let langLabel = NSTextField(labelWithString: L10n.t("language"))
        langLabel.frame = NSRect(x: pad, y: y + 2, width: 70, height: rowH)
        content.addSubview(langLabel)
        let popup = NSPopUpButton(frame: NSRect(x: pad + 76, y: y - 2, width: 184, height: rowH + 2),
                                  pullsDown: false)
        popup.addItems(withTitles: [L10n.t("languageSystem"), "한국어", "English", "日本語", "中文"])
        let cur = UserDefaults.standard.string(forKey: L10n.prefKey) ?? "system"
        popup.selectItem(at: ["system", "ko", "en", "ja", "zh"].firstIndex(of: cur) ?? 0)
        popup.target = self
        popup.action = #selector(prefLanguageChanged(_:))
        content.addSubview(popup)
        y -= rowH + gap

        // Launch at login: reads the live SMAppService status, so a change made in
        // System Settings > Login Items shows here too.
        addRow(checkbox("loginItem", tag: 5, on: launchAtLoginOn))

        window.title = L10n.t("settingsTitle")
        window.contentView = content
        window.setContentSize(NSSize(width: width, height: height))
    }

    @objc private func prefCheckboxChanged(_ sender: NSButton) {
        let on = sender.state == .on
        switch sender.tag {
        case 1:
            hideOnSwitch = on
            rebuildPrefsContent()   // enable or disable the never auto-hide list
        case 2: hideOnReClick = on
        case 3:
            useMinimize = on
            // minimize를 켰는데 시스템 설정이 꺼져 있으면, 켜기를 제안한다.
            if useMinimize && !isMinimizeToAppEnabled() {
                promptEnableMinimizeToApp()
            }
        case 4:
            debugLog = on
            if on { log("debug log on") }
            rebuildPrefsContent()   // enable or disable Show Log in Finder
        case 5:
            setLaunchAtLogin(on)
            sender.state = launchAtLoginOn ? .on : .off   // show the real result
        default: break
        }
        savePreferences()
    }

    private func appName(forBundleID id: String) -> String {
        // localizedName follows the user's language. For apps that are not running,
        // read the raw Info.plist name: the localized lookups follow WinDock's own
        // development region (ko_KR), not the user's language.
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first,
           let name = app.localizedName { return name }
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id),
           let b = Bundle(url: url),
           let name = (b.infoDictionary?["CFBundleDisplayName"] ?? b.infoDictionary?["CFBundleName"]) as? String {
            return name
        }
        return id
    }

    // Add…: a menu of the apps running now (regular apps only, not already listed).
    @objc private func addNeverHideMenu(_ sender: NSButton) {
        let menu = NSMenu()
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> (String, String)? in
                guard let id = app.bundleIdentifier, !neverAutoHide.contains(id),
                      !excludedBundleIDs.contains(id),
                      app.processIdentifier != NSRunningApplication.current.processIdentifier else { return nil }
                return (app.localizedName ?? id, id)
            }
            .sorted { $0.0.localizedCaseInsensitiveCompare($1.0) == .orderedAscending }
        for (name, id) in apps {
            let item = NSMenuItem(title: name, action: #selector(neverHideAdd(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = id
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
    }

    @objc private func removeNeverHideMenu(_ sender: NSButton) {
        let menu = NSMenu()
        for id in neverAutoHide {
            let item = NSMenuItem(title: appName(forBundleID: id), action: #selector(neverHideRemove(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = id
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
    }

    @objc private func neverHideAdd(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String else { return }
        neverAutoHide.append(id)
        savePreferences()
        rebuildPrefsContent()
    }

    @objc private func neverHideRemove(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String else { return }
        neverAutoHide.removeAll { $0 == id }
        savePreferences()
        rebuildPrefsContent()
    }

    @objc private func prefLanguageChanged(_ sender: NSPopUpButton) {
        let codes = ["system", "ko", "en", "ja", "zh"]
        let idx = max(0, min(sender.indexOfSelectedItem, codes.count - 1))
        UserDefaults.standard.set(codes[idx], forKey: L10n.prefKey)
        rebuildMenu()          // 메뉴 라벨 갱신
        rebuildPrefsContent()  // 창 라벨 즉시 갱신
    }

    // macOS '윈도우를 응용 프로그램 아이콘으로 최소화' 설정 여부.
    private func isMinimizeToAppEnabled() -> Bool {
        CFPreferencesAppSynchronize("com.apple.dock" as CFString)
        let val = CFPreferencesCopyAppValue("minimize-to-application" as CFString,
                                            "com.apple.dock" as CFString)
        return (val as? Bool) ?? false
    }

    private func promptEnableMinimizeToApp() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L10n.t("dockSettingTitle")
        alert.informativeText = L10n.t("dockSettingBody")
        alert.addButton(withTitle: L10n.t("turnOn"))
        alert.addButton(withTitle: L10n.t("later"))
        if alert.runModal() == .alertFirstButtonReturn {
            enableMinimizeToApp()
        }
    }

    private func enableMinimizeToApp() {
        let write = Process()
        write.launchPath = "/usr/bin/defaults"
        write.arguments = ["write", "com.apple.dock", "minimize-to-application", "-bool", "true"]
        try? write.run()
        write.waitUntilExit()

        let restart = Process()
        restart.launchPath = "/usr/bin/killall"
        restart.arguments = ["Dock"]
        try? restart.run()
        log("enabled minimize-to-application, restarted Dock")
    }

    @objc private func showLogInFinder() {
        let url = AppDelegate.logURL
        if FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } else {
            NSWorkspace.shared.open(url.deletingLastPathComponent().deletingLastPathComponent())
        }
    }

    @objc private func checkForUpdates() {
        updaterController.checkForUpdates(nil)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Preferences

    private func loadPreferences() {
        let d = UserDefaults.standard
        if d.object(forKey: "isEnabled") != nil {
            isEnabled = d.bool(forKey: "isEnabled")
        }
        if d.object(forKey: "hideOnSwitch") != nil {
            hideOnSwitch = d.bool(forKey: "hideOnSwitch")
        }
        if d.object(forKey: "hideOnReClick") != nil {
            hideOnReClick = d.bool(forKey: "hideOnReClick")
        }
        if d.object(forKey: "useMinimize") != nil {
            useMinimize = d.bool(forKey: "useMinimize")
        }
        debugLog = d.bool(forKey: "debugLog")   // missing key = off
        neverAutoHide = d.stringArray(forKey: "neverAutoHide") ?? []
        rebuildMenu()
    }

    private func savePreferences() {
        let d = UserDefaults.standard
        d.set(isEnabled, forKey: "isEnabled")
        d.set(hideOnSwitch, forKey: "hideOnSwitch")
        d.set(hideOnReClick, forKey: "hideOnReClick")
        d.set(useMinimize, forKey: "useMinimize")
        d.set(debugLog, forKey: "debugLog")
        d.set(neverAutoHide, forKey: "neverAutoHide")
    }
}
