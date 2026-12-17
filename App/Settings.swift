import SwiftUI
import AppKit
import Combine

final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?
    private var titleSub: AnyCancellable?

    func show(model: BatteryModel) {
        if window == nil {
            titleSub = model.$config.map(\.language).removeDuplicates().sink { [weak self] lang in
                self?.window?.title = lang.t("Settings", "Настройки")
            }
            let host = NSHostingController(rootView: SettingsView().environmentObject(model))
            host.sizingOptions = .preferredContentSize
            let w = NSWindow(contentViewController: host)
            w.styleMask = [.titled, .closable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        window?.title = model.config.language.t("Settings", "Настройки")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    @EnvironmentObject var m: BatteryModel
    @ObservedObject private var updater = Updater.shared

    private let p = Palette.butter
    private var L: AppLanguage { m.config.language }
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 12) {
                    if let icon = NSApp.applicationIconImage {
                        Image(nsImage: icon).resizable().frame(width: 40, height: 40)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("Settings", "Настройки")).font(.system(size: 20, weight: .bold))
                        Text("Buttery · \(L.t("Version", "Версия")) \(version)").font(.system(size: 11)).foregroundStyle(p.text3)
                    }
                }

                section(L.t("General", "Основные")) {
                    Card {
                        ToggleRow(title: L.t("Percentage in menu bar", "Процент в строке меню"), isOn: $m.showPercent)
                        Divider1()
                        ToggleRow(title: L.t("Notifications", "Уведомления"),
                                  hint: L.t("Limit reached, overheating, discharge and calibration finished",
                                            "Лимит достигнут, перегрев, разряд и калибровка завершены"), isOn: $m.notifications)
                        Divider1()
                        ToggleRow(title: L.t("Open at login", "Открывать при входе"),
                                  isOn: Binding(get: { m.launchAtLogin }, set: { m.setLaunchAtLogin($0) }))
                    }
                }

                section(L.t("Charging", "Зарядка")) {
                    Card {
                        ToggleRow(title: L.t("Sailing", "Плавание"),
                                  hint: L.t("Don't recharge until the charge drops N% below the limit",
                                            "Не подзаряжать, пока заряд не упадёт на N% ниже лимита"), isOn: $m.config.sailing)
                        if m.config.sailing {
                            sliderRow(L.t("Range", "Диапазон"), "\(m.config.sailingRange)%", Double(m.config.sailingRange), 1...20, 1) {
                                m.config.sailingRange = Int($0)
                            }
                        }
                        Divider1()
                        ToggleRow(title: L.t("Auto discharge", "Авторазряд"),
                                  hint: L.t("If above the limit, run on battery down to the limit",
                                            "Если заряд выше лимита, работать от батареи до лимита"), isOn: $m.config.autoDischarge)
                        Divider1()
                        ToggleRow(title: L.t("Heat protection", "Защита от перегрева"),
                                  hint: L.t("Pause charging when the battery is hot", "Пауза зарядки, когда батарея горячая"),
                                  isOn: $m.config.heatProtection)
                        if m.config.heatProtection {
                            sliderRow(L.t("Threshold", "Порог"), String(format: "%.0f °C", m.config.maxTemperature),
                                      m.config.maxTemperature, 30...45, 1) { m.config.maxTemperature = $0 }
                        }
                    }
                    note(L.t("Turn off “Optimized Battery Charging” in System Settings → Battery so it doesn't conflict with the limit.",
                             "Выключите «Оптимизированную зарядку» в Настройках → Аккумулятор, чтобы она не спорила с лимитом."))
                }

                section(L.t("During sleep", "Во время сна")) {
                    Card {
                        ForEach(Array(ButteryConfig.SleepBehavior.allCases.enumerated()), id: \.element) { index, option in
                            if index > 0 { Divider1() }
                            Button { m.config.sleepBehavior = option } label: {
                                HStack {
                                    Text(option.title(L)).font(.system(size: 13, weight: .medium))
                                    Spacer()
                                    if m.config.sleepBehavior == option {
                                        Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(p.accent)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(m.config.sleepBehavior == option ? .isSelected : [])
                        }
                    }
                    note(L.t("So the Mac doesn't charge to 100% with the lid closed.",
                             "Чтобы Mac не зарядился до 100% с закрытой крышкой."))
                    if m.helperRunning && m.status?.chargeKey == nil && m.config.sleepBehavior == .stopCharging {
                        note(L.t("This Mac has no charge-inhibit key, so it may top up during sleep. “Stay awake until limit” is more reliable.",
                                 "На этом Mac нет ключа запрета зарядки, поэтому во сне он может дозарядиться. Надёжнее выбрать «Не спать до лимита»."),
                             color: p.accent)
                    }
                }

                section("MagSafe") {
                    Card {
                        ToggleRow(title: L.t("Color by limit", "Цвет по лимиту"),
                                  hint: L.t("Green when holding, orange when charging", "Зелёный, пока удерживается, оранжевый, пока заряжается"),
                                  isOn: $m.config.magsafeLED)
                        if m.config.magsafeLED {
                            Divider1()
                            ToggleRow(title: L.t("Blink at limit", "Мигнуть на лимите"),
                                      hint: L.t("The light blinks green when the charge reaches the limit",
                                                "Индикатор мигает зелёным, когда заряд дошёл до лимита"), isOn: $m.config.ledBlinkOnLimit)
                        }
                        Divider1()
                        ToggleRow(title: L.t("Light off at night", "Гасить ночью"),
                                  hint: L.t("So the light doesn't glow in the bedroom", "Чтобы индикатор не светил в спальне"),
                                  isOn: $m.config.ledNightOff)
                        if m.config.ledNightOff {
                            HStack(spacing: 8) {
                                Text(L.t("From", "С")).foregroundStyle(p.text3)
                                hourPicker($m.config.nightFrom)
                                Text(L.t("to", "до")).foregroundStyle(p.text3)
                                hourPicker($m.config.nightTo)
                                Spacer()
                            }
                            .font(.system(size: 12))
                            .padding(.horizontal, 16).padding(.bottom, 12)
                        }
                    }
                }

                section(L.t("Appearance", "Оформление")) {
                    Card {
                        sliderRow(L.t("Transparency", "Прозрачность"), "\(Int((m.transparency * 100).rounded()))%", m.transparency, 0...0.5, 0.01) {
                            m.transparency = $0
                        }
                        if #available(macOS 26, *) {
                            Divider1()
                            sliderRow("Liquid Glass", "\(Int((m.liquidGlass * 100).rounded()))%", m.liquidGlass, 0...1, 0.01) {
                                m.liquidGlass = $0
                            }
                        }
                    }
                }

                section(L.t("Helper", "Помощник")) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Circle().fill(m.helperRunning ? p.accent : p.text3).frame(width: 7, height: 7)
                                Text(helperStatus).font(.system(size: 13, weight: .medium))
                                Spacer()
                                Button(helperAction) {
                                    m.helperRunning && !m.helperOutdated ? m.uninstallHelper() : m.installHelper()
                                }
                                .buttonStyle(AccentButtonStyle(filled: !m.helperRunning || m.helperOutdated))
                                .disabled(m.busy)
                            }
                            Text(L.t("A background service with admin rights controls charging via the SMC and keeps working when the app is closed.",
                                     "Фоновая служба с правами администратора управляет зарядкой через SMC и работает, даже когда приложение закрыто."))
                                .font(.system(size: 11)).foregroundStyle(p.text3).fixedSize(horizontal: false, vertical: true)
                            if let err = m.helperError {
                                Text(err).font(.system(size: 11)).foregroundStyle(p.danger).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(16)
                    }
                }

                section(L.t("Updates", "Обновления")) {
                    Card {
                        HStack {
                            Text(updateStatus).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Button(updateAction) { updater.available == nil ? updater.check() : updater.install() }
                                .buttonStyle(AccentButtonStyle(filled: updater.available != nil))
                                .disabled(updater.state == .checking || updater.state == .installing)
                        }
                        .padding(16)
                    }
                }

                section(L.t("Language", "Язык")) {
                    Card {
                        ForEach(Array(AppLanguage.allCases.enumerated()), id: \.element) { index, lang in
                            if index > 0 { Divider1() }
                            Button { m.config.language = lang } label: {
                                HStack {
                                    Text(lang.title).font(.system(size: 13, weight: .medium))
                                    Spacer()
                                    if m.config.language == lang {
                                        Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(p.accent)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .padding(.bottom, 24)
            .frame(width: 440, alignment: .leading)
        }
        .overlay(alignment: .top) {
            LinearGradient(colors: [p.background, p.background, p.background.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 44).ignoresSafeArea(edges: .top).allowsHitTesting(false)
        }
        .frame(width: 440, height: 680)
        .foregroundStyle(p.text)
        .background(p.background.ignoresSafeArea())
        .environment(\.liquidGlass, m.liquidGlass)
        .preferredColorScheme(.dark)
    }

    private var helperStatus: String {
        if !m.helperRunning { return L.t("Not installed", "Не установлен") }
        return m.helperOutdated ? L.t("Helper is outdated", "Помощник устарел") : L.t("Helper active", "Помощник активен")
    }

    private var helperAction: String {
        if m.busy { return L.t("Working…", "Подождите…") }
        if !m.helperRunning { return L.t("Install", "Установить") }
        return m.helperOutdated ? L.t("Update", "Обновить") : L.t("Remove", "Удалить")
    }

    private var updateStatus: String {
        switch updater.state {
        case .checking: return L.t("Checking…", "Проверяем…")
        case .installing: return L.t("Updating…", "Обновление…")
        case .checkFailed: return L.t("Couldn’t check for updates", "Не удалось проверить обновления")
        case .installFailed: return L.t("Update failed. Download it from GitHub.", "Не удалось обновить. Скачайте с GitHub.")
        case .upToDate: return L.t("You have the latest version", "Установлена последняя версия")
        case .idle: return updater.available.map { L.t("Available: \($0.version)", "Доступна версия \($0.version)") } ?? L.t("Updates", "Обновления")
        }
    }

    private var updateAction: String {
        updater.available.map { L.t("Update to \($0.version)", "Обновить до \($0.version)") } ?? L.t("Check", "Проверить")
    }

    private func sliderRow(_ title: String, _ shown: String, _ value: Double, _ range: ClosedRange<Double>, _ step: Double,
                           onChange: @escaping (Double) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.system(size: 13, weight: .medium))
                Spacer()
                Text(shown).font(p.number(12)).monospacedDigit().foregroundStyle(p.text2)
            }
            LevelSlider(title: title, value: value, range: range, step: step, onChange: onChange)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    private func hourPicker(_ value: Binding<Int>) -> some View {
        Picker("", selection: value) {
            ForEach(0..<24, id: \.self) { Text(String(format: "%02d:00", $0)).tag($0) }
        }
        .labelsHidden().fixedSize()
    }

    private func note(_ text: String, color: Color? = nil) -> some View {
        Text(text).font(.system(size: 11)).foregroundStyle(color ?? p.text3)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 16)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(text: title).padding(.leading, 16)
            content()
        }
    }
}

struct ToggleRow: View {
    let title: String
    var hint: String? = nil
    @Binding var isOn: Bool
    @Environment(\.palette) private var p

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .medium))
                if let hint {
                    Text(hint).font(.system(size: 11)).foregroundStyle(p.text3).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            Toggle(title, isOn: $isOn).toggleStyle(PillToggleStyle())
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}
