import SwiftUI
import Charts

struct ContentView: View {
    @EnvironmentObject var m: BatteryModel
    @State private var showSettings: Bool
    @State private var showDetails: Bool

    private var L: AppLanguage { m.config.language }

    init(expanded: Bool = false) {
        _showSettings = State(initialValue: expanded)
        _showDetails = State(initialValue: expanded)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if !m.helperRunning || m.helperOutdated { helperSection }
            if let app = m.conflictingApp { warning(L.t("\(app) is running. Quit it — the two apps will fight each other.", "Запущен \(app). Закройте его — два приложения будут мешать друг другу.")) }
            if let e = m.helperError ?? (m.helperRunning ? m.status?.error : nil) { warning(e) }
            Divider()
            batterySection
            Divider()
            limitSection
            actions
            Divider()
            statsSection
            Divider()
            settingsSection
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 320)
        .onAppear { m.setVisible(true) }
        .onDisappear { m.setVisible(false) }
        .onChange(of: showSettings) { _, open in if open { showDetails = false } }
        .onChange(of: showDetails) { _, open in if open { showSettings = false } }
    }

    private var header: some View {
        HStack {
            Text("Buttery").font(.headline)
            Spacer()
            Toggle("", isOn: $m.config.enabled)
                .toggleStyle(.switch).controlSize(.small).labelsHidden()
                .disabled(!m.helperRunning)
                .help(L.t("Charge control", "Управление зарядкой"))
                .accessibilityLabel(L.t("Charge control", "Управление зарядкой"))
        }
    }

    private var batterySection: some View {
        let pct = m.info?.percent ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(pct)%").font(.system(size: 28, weight: .semibold)).monospacedDigit()
                if m.info?.isCharging == true {
                    Image(systemName: "bolt.fill").foregroundStyle(.secondary).accessibilityLabel(L.t("Charging", "Заряжается"))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    if m.state != .system { Text(m.state.title(L)).font(.callout.weight(.medium)) }
                    if let t = timeText { Text(t).font(.caption).foregroundStyle(.secondary) }
                }
            }
            BatteryBar(percent: pct, limit: m.config.enabled ? m.config.limit : nil, tint: tint)
            Text(m.stateDetail).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var tint: Color {
        switch m.state {
        case .heat, .unsupported: return .red
        case .system, .onBattery: return .secondary
        default: return .accentColor
        }
    }

    private var timeText: String? {
        guard let i = m.info else { return nil }
        let mins = i.isCharging ? i.timeToFull : (i.externalConnected ? nil : i.timeToEmpty)
        guard let mins else { return nil }
        let time = String(format: "%d:%02d", mins / 60, mins % 60)
        return i.isCharging ? L.t("full in \(time)", "до полной \(time)") : L.t("\(time) left", "осталось \(time)")
    }

    private var limitSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L.t("Charge limit", "Лимит заряда"))
                Spacer()
                Text("\(m.config.limit)%").monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: Binding(get: { Double(m.config.limit) }, set: { m.config.limit = Int($0.rounded()) }),
                   in: 20...100)
                .accessibilityLabel(L.t("Charge limit", "Лимит заряда"))
            Picker("", selection: $m.config.limit) {
                ForEach([50, 60, 70, 80, 90, 100], id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().frame(maxWidth: .infinity)
        }
        .disabled(!m.config.enabled)
    }

    private var actions: some View {
        HStack(spacing: 6) {
            action(L.t("To 100%", "До 100%"), isOn: m.config.topUp, toggle: m.toggleTopUp)
                .help(L.t("Charge to 100% once (e.g. before a trip)", "Однократно зарядить до 100% (например, перед поездкой)"))
            action(L.t("Discharge", "Разрядить"), isOn: m.dischargeActive, toggle: m.toggleDischarge)
                .help(L.t("Run on battery until the charge drops to the limit, even when plugged in", "Работать от батареи, пока заряд не опустится до лимита, даже если зарядка подключена"))
            action(L.t("Calibrate", "Калибровка"), isOn: m.calibrationActive, toggle: m.toggleCalibration)
                .help(L.t("Discharge to 15% → charge to 100% → 1 hour at 100% → discharge to limit. Keep the charger connected.", "Разряд до 15% → заряд до 100% → час на 100% → разряд до лимита. Держите зарядку подключённой."))
        }
        .disabled(!m.helperRunning)
    }

    private func action(_ title: String, isOn: Bool, toggle: @escaping () -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: { _ in toggle() })) {
            Text(title).lineLimit(1).frame(maxWidth: .infinity)
        }
        .toggleStyle(.button)
    }

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let i = m.info {
                detail(L.t("Health", "Здоровье"), String(format: "%.0f%%", i.health * 100))
                detail(L.t("Cycles", "Циклы"), L.t("\(i.cycleCount) of \(i.designCycles)", "\(i.cycleCount) из \(i.designCycles)"))
                detail(L.t("Temperature", "Температура"), i.temperature.map { String(format: "%.1f °C", $0) } ?? "—")
                if showDetails {
                    detail(L.t("Battery power", "Мощность батареи"), String(format: L.t("%+.1f W", "%+.1f Вт"), i.batteryPower))
                    detail(L.t("From AC", "От сети"), i.externalConnected ? String(format: L.t("%.1f W", "%.1f Вт"), i.systemPowerIn ?? 0) : "—")
                    if let w = i.adapterWatts { detail(L.t("Adapter", "Адаптер"), L.t("\(w) W", "\(w) Вт")) }
                    detail(L.t("Voltage", "Напряжение"), String(format: L.t("%.2f V", "%.2f В"), i.voltage))
                    detail(L.t("Capacity", "Ёмкость"), "\(i.nominalCapacity) / \(i.designCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Remaining", "Осталось"), "\(i.remainingCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Current", "Ток"), String(format: L.t("%.2f A", "%.2f А"), i.amperage))
                    if let s = i.systemLoad { detail(L.t("Mac power draw", "Потребление Mac"), String(format: L.t("%.1f W", "%.1f Вт"), s)) }
                    detail(L.t("Charge key", "Ключ зарядки"), m.status?.chargeKey ?? (m.status?.holdViaAdapter == true || m.status?.adapterKey != nil ? L.t("none — holding via adapter", "нет — удержание через адаптер") : "—"))
                    detail(L.t("Adapter key", "Ключ адаптера"), m.status?.adapterKey ?? "—")
                    if let h = m.status?.history, h.count > 2 { HistoryChart(values: h, limit: m.config.limit, title: L.t("Charge over the last \(max(1, h.count * 5 / 60)) h", "Заряд за последние \(max(1, h.count * 5 / 60)) ч")) }
                }
            }
            disclosure(showDetails ? L.t("Hide details", "Скрыть подробности") : L.t("Details", "Подробнее"), isOpen: $showDetails)
        }
    }

    private func detail(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v).foregroundStyle(.secondary).monospacedDigit() }
            .font(.callout)
    }

    private func disclosure(_ title: String, isOpen: Binding<Bool>) -> some View {
        Button { withAnimation(.easeOut(duration: 0.18)) { isOpen.wrappedValue.toggle() } } label: {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isOpen.wrappedValue ? 90 : 0))
            }
            .font(.callout)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            disclosure(L.t("Settings", "Настройки"), isOpen: $showSettings)

                if showSettings {
                    row(L.t("Sailing", "Плавание"), L.t("Don't recharge until the charge drops N% below the limit", "Не подзаряжать, пока заряд не упадёт на N% ниже лимита"), isOn: $m.config.sailing)
                    if m.config.sailing {
                        Stepper(L.t("Range: \(m.config.sailingRange)%", "Диапазон: \(m.config.sailingRange)%"), value: $m.config.sailingRange, in: 1...20)
                            .font(.system(size: 11.5)).padding(.leading, 2)
                    }
                    row(L.t("Auto discharge", "Авторазряд"), L.t("If above the limit, run on battery down to the limit", "Если заряд выше лимита — работать от батареи до лимита"), isOn: $m.config.autoDischarge)
                    row(L.t("Heat protection", "Защита от перегрева"), L.t("Pause charging when the battery is hot", "Пауза зарядки, когда батарея горячая"), isOn: $m.config.heatProtection)
                    if m.config.heatProtection {
                        Stepper(String(format: L.t("Threshold: %.0f °C", "Порог: %.0f °C"), m.config.maxTemperature),
                                value: $m.config.maxTemperature, in: 30...45, step: 1)
                            .font(.system(size: 11.5)).padding(.leading, 2)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L.t("During sleep", "Во время сна")).font(.system(size: 12))
                            Text(L.t("so the Mac doesn't charge to 100% with the lid closed", "чтобы Mac не зарядился до 100% с закрытой крышкой")).font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Picker("", selection: $m.config.sleepBehavior) {
                            ForEach(ButteryConfig.SleepBehavior.allCases) { Text($0.title(L)).tag($0) }
                        }
                        .labelsHidden().controlSize(.small).fixedSize()
                    }
                    if m.helperRunning && m.status?.chargeKey == nil && m.config.sleepBehavior == .stopCharging {
                        Text(L.t("This Mac has no charge-inhibit key, so it may top up during sleep. “Stay awake until limit” is more reliable.", "На этом Mac нет ключа запрета зарядки, поэтому во сне он может дозарядиться. Надёжнее выбрать «Не спать до лимита»."))
                            .font(.system(size: 10)).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    row(L.t("MagSafe color by limit", "Цвет MagSafe по лимиту"), L.t("Green — holding, orange — charging", "Зелёный — удерживается, оранжевый — заряжается"), isOn: $m.config.magsafeLED)
                    if m.config.magsafeLED {
                        row(L.t("Blink at limit", "Мигнуть на лимите"), L.t("The light blinks green when the charge reaches the limit", "Индикатор мигает зелёным, когда заряд дошёл до лимита"), isOn: $m.config.ledBlinkOnLimit)
                            .padding(.leading, 10)
                    }
                    row(L.t("MagSafe light off at night", "Гасить MagSafe ночью"), L.t("So the light doesn't glow in the bedroom", "Чтобы индикатор не светил в спальне"), isOn: $m.config.ledNightOff)
                    if m.config.ledNightOff {
                        HStack(spacing: 6) {
                            Text(L.t("from", "с")).foregroundStyle(.secondary)
                            hourPicker($m.config.nightFrom)
                            Text(L.t("to", "до")).foregroundStyle(.secondary)
                            hourPicker($m.config.nightTo)
                            Spacer()
                        }
                        .font(.system(size: 11.5)).padding(.leading, 10)
                    }
                    Divider()
                    HStack {
                        Text(L.t("Language", "Язык")).font(.system(size: 12))
                        Spacer()
                        Picker("", selection: $m.config.language) {
                            ForEach(AppLanguage.allCases) { Text($0.title).tag($0) }
                        }
                        .labelsHidden().pickerStyle(.segmented).controlSize(.small).fixedSize()
                    }
                    row(L.t("Notifications", "Уведомления"), L.t("Limit reached, overheating, discharge and calibration finished", "Лимит достигнут, перегрев, разряд и калибровка завершены"), isOn: $m.notifications)
                    row(L.t("Percentage in menu bar", "Процент в строке меню"), nil, isOn: $m.showPercent)
                    row(L.t("Open at login", "Открывать при входе"), nil, isOn: Binding(get: { m.launchAtLogin }, set: { m.setLaunchAtLogin($0) }))
                    Text(L.t("Tip: turn off “Optimized Battery Charging” in System Settings → Battery so it doesn't conflict with the limit.", "Совет: выключите «Оптимизированную зарядку» в Настройках → Аккумулятор, чтобы она не спорила с лимитом."))
                        .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
        }
    }

    private func hourPicker(_ value: Binding<Int>) -> some View {
        Picker("", selection: value) {
            ForEach(0..<24, id: \.self) { Text(String(format: "%02d:00", $0)).tag($0) }
        }
        .labelsHidden().controlSize(.small).fixedSize()
    }

    private func row(_ title: String, _ sub: String?, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12))
                if let sub { Text(sub).font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
            Toggle("", isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.mini)
        }
        .contentShape(Rectangle())
        .onTapGesture { isOn.wrappedValue.toggle() }
    }

    private var helperSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(m.helperOutdated ? L.t("Helper is outdated", "Помощник устарел") : L.t("Helper required", "Нужен помощник")).font(.callout.weight(.semibold))
            Text(m.helperOutdated
                 ? L.t("Update the background service to match this app version.", "Обновите фоновую службу до версии этого приложения.")
                 : L.t("A background service with admin rights controls charging via the SMC and keeps working when the app is closed.", "Фоновая служба с правами администратора управляет зарядкой через SMC и работает, даже когда приложение закрыто."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(m.busy ? L.t("Installing…", "Устанавливаю…") : (m.helperOutdated ? L.t("Update", "Обновить") : L.t("Install", "Установить"))) { m.installHelper() }
                .buttonStyle(.borderedProminent).disabled(m.busy)
        }
    }

    private func warning(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(text).font(.caption).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        HStack {
            if m.helperRunning {
                Menu {
                    Button(L.t("Reinstall helper", "Переустановить помощник")) { m.installHelper() }
                    Button(L.t("Remove helper", "Удалить помощник")) { m.uninstallHelper() }
                } label: {
                    Text(L.t("Service running", "Служба работает")).font(.system(size: 11))
                }
                .menuStyle(.borderlessButton).fixedSize().foregroundStyle(.secondary)
            }
            Spacer()
            if let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                Text("v\(v)").font(.system(size: 10)).foregroundStyle(.tertiary)
            }
            Button(L.t("Quit", "Выйти")) { NSApp.terminate(nil) }
                .buttonStyle(.plain).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                .keyboardShortcut("q")
        }
        .padding(.horizontal, 2)
    }
}

struct BatteryBar: View {
    let percent: Int
    let limit: Int?
    let tint: Color

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(tint).frame(width: max(6, w * CGFloat(percent) / 100))
                if let limit, limit < 100 {
                    Capsule().fill(.primary).frame(width: 2, height: 12)
                        .offset(x: w * CGFloat(limit) / 100 - 1)
                }
            }
        }
        .frame(height: 6)
        .padding(.vertical, 3)
        .accessibilityHidden(true)
    }
}

struct HistoryChart: View {
    let values: [Int]
    let limit: Int
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Chart {
                ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                    LineMark(x: .value("t", i), y: .value("%", v))
                        .foregroundStyle(Color.accentColor).lineStyle(StrokeStyle(lineWidth: 1.5))
                }
                RuleMark(y: .value("limit", limit)).foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            .chartYScale(domain: 0...100)
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: [0, 50, 100]) { _ in AxisGridLine(); AxisValueLabel() } }
            .frame(height: 70)
        }
        .padding(.top, 6)
    }
}
