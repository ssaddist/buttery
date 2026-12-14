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
        VStack(spacing: 12) {
            header
            if !m.helperRunning || m.helperOutdated { helperCard }
            if let app = m.conflictingApp { warning(L.t("\(app) is running. Quit it — the two apps will fight each other.", "Запущен \(app). Закройте его — два приложения будут мешать друг другу.")) }
            if let e = m.helperError ?? (m.helperRunning ? m.status?.error : nil) { warning(e) }
            Rule()
            batterySection
            Rule()
            limitSection
            actions
            Rule()
            statsSection
            Rule()
            settingsSection
            Rule()
            footer
        }
        .padding(14)
        .frame(width: 340)
        .background(Butter.bg)
        .foregroundStyle(Butter.text)
        .tint(Butter.butter)
        .environment(\.colorScheme, .dark)
        .onAppear { m.setVisible(true) }
        .onDisappear { m.setVisible(false) }
        .onChange(of: showSettings) { _, open in if open { showDetails = false } }
        .onChange(of: showDetails) { _, open in if open { showSettings = false } }
    }

    private var header: some View {
        HStack(spacing: 8) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon).resizable().frame(width: 26, height: 26)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("Buttery").font(.system(size: 15, weight: .bold, design: .rounded))
                Text(L.t("battery charge limiter", "лимит заряда батареи")).font(.system(size: 10.5)).foregroundStyle(Butter.text3)
            }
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
        let tint = Butter.tint(for: m.state)
        return VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    (Text("\(pct)").font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit()
                    + Text("%").font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundColor(Butter.text2))
                        .contentTransition(.numericText())
                    if m.info?.isCharging == true {
                        Image(systemName: "bolt.fill").font(.system(size: 15)).foregroundStyle(Butter.butter)
                            .accessibilityLabel(L.t("Charging", "Заряжается"))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        if m.state != .system {
                            HStack(spacing: 5) {
                                Rectangle().fill(tint).frame(width: 6, height: 6)
                                Text(m.state.title(L)).font(.system(size: 12, weight: .semibold))
                            }
                        }
                        if let t = timeText { Text(t).font(.system(size: 11)).foregroundStyle(Butter.text3) }
                    }
                }
                BatteryBar(percent: pct, limit: m.config.enabled ? m.config.limit : nil,
                           sailFloor: m.config.sailing && m.config.enabled ? m.config.limit - m.config.sailingRange : nil,
                           tint: tint)
                Text(m.stateDetail).font(.system(size: 11.5)).foregroundStyle(Butter.text2)
                    .fixedSize(horizontal: false, vertical: true)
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
            HStack(alignment: .firstTextBaseline) {
                Text(L.t("Charge limit", "Лимит заряда")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Butter.text2)
                Spacer()
                Text("\(m.config.limit)%").font(.system(size: 15, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(Butter.butter)
            }
            Slider(value: Binding(get: { Double(m.config.limit) }, set: { m.config.limit = Int($0.rounded()) }),
                   in: 20...100)
                .controlSize(.small)
                .accessibilityLabel(L.t("Charge limit", "Лимит заряда"))
            Segments {
                ForEach([50, 60, 70, 80, 90, 100], id: \.self) { v in
                    if v > 50 { Rule(vertical: true) }
                    Button("\(v)") { m.config.limit = v }
                        .buttonStyle(SegmentButtonStyle(active: m.config.limit == v))
                }
            }
        }
        .disabled(!m.config.enabled)
        .opacity(m.config.enabled ? 1 : 0.5)
    }

    private var actions: some View {
        Segments {
            Button(L.t("To 100%", "До 100%")) { m.toggleTopUp() }
                .buttonStyle(SegmentButtonStyle(active: m.config.topUp))
                .help(L.t("Charge to 100% once (e.g. before a trip)", "Однократно зарядить до 100% (например, перед поездкой)"))
            Rule(vertical: true)
            Button(L.t("Discharge", "Разрядить")) { m.toggleDischarge() }
                .buttonStyle(SegmentButtonStyle(active: m.dischargeActive))
                .help(L.t("Run on battery until the charge drops to the limit, even when plugged in", "Работать от батареи, пока заряд не опустится до лимита, даже если зарядка подключена"))
            Rule(vertical: true)
            Button(L.t("Calibrate", "Калибровка")) { m.toggleCalibration() }
                .buttonStyle(SegmentButtonStyle(active: m.calibrationActive))
                .help(L.t("Discharge to 15% → charge to 100% → 1 hour at 100% → discharge to limit. Keep the charger connected.", "Разряд до 15% → заряд до 100% → час на 100% → разряд до лимита. Держите зарядку подключённой."))
        }
        .disabled(!m.helperRunning)
        .opacity(m.helperRunning ? 1 : 0.5)
    }

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let i = m.info {
                Grid(alignment: .topLeading, horizontalSpacing: 10, verticalSpacing: 10) {
                    GridRow {
                        Stat(title: L.t("Health", "Здоровье"), value: String(format: "%.0f%%", i.health * 100),
                             color: i.health > 0.7 ? Butter.text : Butter.alert)
                        Stat(title: L.t("Cycles", "Циклы"), value: "\(i.cycleCount)", sub: L.t("of \(i.designCycles)", "из \(i.designCycles)"))
                        Stat(title: L.t("Temperature", "Температура"), value: i.temperature.map { String(format: "%.1f°", $0) } ?? "—",
                             color: (i.temperature ?? 0) > 40 ? Butter.alert : Butter.text)
                    }
                    Rule().gridCellColumns(3)
                    GridRow {
                        Stat(title: L.t("Battery", "Батарея"), value: String(format: L.t("%+.1f W", "%+.1f Вт"), i.batteryPower))
                        Stat(title: L.t("From AC", "От сети"), value: i.externalConnected ? String(format: L.t("%.1f W", "%.1f Вт"), i.systemPowerIn ?? 0) : "—",
                             sub: i.adapterWatts.map { L.t("\($0) W adapter", "адаптер \($0) Вт") })
                        Stat(title: L.t("Voltage", "Напряжение"), value: String(format: L.t("%.2f V", "%.2f В"), i.voltage))
                    }
                }
            }
            if showDetails, let i = m.info {
                VStack(alignment: .leading, spacing: 4) {
                    detail(L.t("Capacity", "Ёмкость"), "\(i.nominalCapacity) / \(i.designCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Remaining", "Осталось"), "\(i.remainingCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Current", "Ток"), String(format: L.t("%.2f A", "%.2f А"), i.amperage))
                    if let s = i.systemLoad { detail(L.t("Mac power draw", "Потребление Mac"), String(format: L.t("%.1f W", "%.1f Вт"), s)) }
                    detail(L.t("Charge key", "Ключ зарядки"), m.status?.chargeKey ?? (m.status?.holdViaAdapter == true || m.status?.adapterKey != nil ? L.t("none — holding via adapter", "нет — удержание через адаптер") : "—"))
                    detail(L.t("Adapter key", "Ключ адаптера"), m.status?.adapterKey ?? "—")
                }
                if let h = m.status?.history, h.count > 2 { HistoryChart(values: h, limit: m.config.limit, title: L.t("Charge over the last \(max(1, h.count * 5 / 60)) h", "Заряд за последние \(max(1, h.count * 5 / 60)) ч")) }
            }
            Button(showDetails ? L.t("Hide details", "Скрыть подробности") : L.t("Details", "Подробнее")) { showDetails.toggle() }
                .buttonStyle(.plain).font(.system(size: 11)).foregroundStyle(Butter.text3)
                .frame(maxWidth: .infinity)
        }
    }

    private func detail(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(Butter.text3); Spacer(); Text(v).foregroundStyle(Butter.text2).monospacedDigit() }
            .font(.system(size: 11))
    }

    private var settingsSection: some View {
            VStack(alignment: .leading, spacing: 9) {
                Button { withAnimation(.easeOut(duration: 0.18)) { showSettings.toggle() } } label: {
                    HStack {
                        Image(systemName: "slider.horizontal.3")
                        Text(L.t("Settings", "Настройки")).font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.down").rotationEffect(.degrees(showSettings ? 180 : 0))
                    }
                    .foregroundStyle(Butter.text2).contentShape(Rectangle())
                }
                .buttonStyle(.plain)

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
                            Text(L.t("so the Mac doesn't charge to 100% with the lid closed", "чтобы Mac не зарядился до 100% с закрытой крышкой")).font(.system(size: 10)).foregroundStyle(Butter.text3)
                        }
                        Spacer()
                        Picker("", selection: $m.config.sleepBehavior) {
                            ForEach(ButteryConfig.SleepBehavior.allCases) { Text($0.title(L)).tag($0) }
                        }
                        .labelsHidden().controlSize(.small).fixedSize()
                    }
                    if m.helperRunning && m.status?.chargeKey == nil && m.config.sleepBehavior == .stopCharging {
                        Text(L.t("This Mac has no charge-inhibit key, so it may top up during sleep. “Stay awake until limit” is more reliable.", "На этом Mac нет ключа запрета зарядки, поэтому во сне он может дозарядиться. Надёжнее выбрать «Не спать до лимита»."))
                            .font(.system(size: 10)).foregroundStyle(Butter.butter)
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
                            Text(L.t("from", "с")).foregroundStyle(Butter.text3)
                            hourPicker($m.config.nightFrom)
                            Text(L.t("to", "до")).foregroundStyle(Butter.text3)
                            hourPicker($m.config.nightTo)
                            Spacer()
                        }
                        .font(.system(size: 11.5)).padding(.leading, 10)
                    }
                    Rule()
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
                        .font(.system(size: 10)).foregroundStyle(Butter.text3).fixedSize(horizontal: false, vertical: true)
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
                if let sub { Text(sub).font(.system(size: 10)).foregroundStyle(Butter.text3).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
            Toggle("", isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.mini)
        }
        .contentShape(Rectangle())
        .onTapGesture { isOn.wrappedValue.toggle() }
    }

    private var helperCard: some View {
            VStack(alignment: .leading, spacing: 8) {
                Label(m.helperOutdated ? L.t("Helper is outdated", "Помощник устарел") : L.t("Helper required", "Нужен помощник"), systemImage: "lock.shield")
                    .font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Butter.butter)
                Text(m.helperOutdated
                     ? L.t("Update the background service to match this app version.", "Обновите фоновую службу до версии этого приложения.")
                     : L.t("A background service with admin rights controls charging via the SMC and keeps working when the app is closed.", "Фоновая служба с правами администратора управляет зарядкой через SMC и работает, даже когда приложение закрыто."))
                    .font(.system(size: 11)).foregroundStyle(Butter.text2).fixedSize(horizontal: false, vertical: true)
                Button(m.busy ? L.t("Installing…", "Устанавливаю…") : (m.helperOutdated ? L.t("Update", "Обновить") : L.t("Install", "Установить"))) { m.installHelper() }
                    .buttonStyle(SegmentButtonStyle(active: true)).clipShape(RoundedRectangle(cornerRadius: Butter.radius)).disabled(m.busy)
            }
    }

    private func warning(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Butter.alert)
            Text(text).font(.system(size: 11)).foregroundStyle(Butter.text2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: Butter.radius).strokeBorder(Butter.alert.opacity(0.6)))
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
                .menuStyle(.borderlessButton).fixedSize().foregroundStyle(Butter.text3)
            }
            Spacer()
            if let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                Text("v\(v)").font(.system(size: 10)).foregroundStyle(Butter.text3)
            }
            Button(L.t("Quit", "Выйти")) { NSApp.terminate(nil) }
                .buttonStyle(.plain).font(.system(size: 11, weight: .medium)).foregroundStyle(Butter.text3)
                .keyboardShortcut("q")
        }
        .padding(.horizontal, 2)
    }
}

struct Stat: View {
    let title: String
    let value: String
    var sub: String? = nil
    var color: Color = Butter.text
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 10, weight: .medium)).foregroundStyle(Butter.text3)
            Text(value).font(.system(size: 15, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.7)
            if let sub { Text(sub).font(.system(size: 9.5)).foregroundStyle(Butter.text3).lineLimit(1) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct BatteryBar: View {
    let percent: Int
    let limit: Int?
    let sailFloor: Int?
    let tint: Color

    var body: some View {
        VStack(spacing: 3) {
            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .leading) {
                    Butter.fill
                    if let sailFloor, let limit, sailFloor < limit {
                        Butter.butter.opacity(0.18)
                            .frame(width: w * CGFloat(limit - sailFloor) / 100)
                            .offset(x: w * CGFloat(sailFloor) / 100)
                    }
                    tint.frame(width: w * CGFloat(percent) / 100)
                        .animation(.easeOut(duration: 0.25), value: percent)
                }
                .clipShape(RoundedRectangle(cornerRadius: Butter.radius))
                .overlay(RoundedRectangle(cornerRadius: Butter.radius).strokeBorder(Butter.rule))
                .overlay(alignment: .leading) {
                    if let limit, limit < 100 {
                        Rectangle().fill(Butter.text).frame(width: 2, height: 28)
                            .offset(x: w * CGFloat(limit) / 100 - 1)
                    }
                }
            }
            .frame(height: 22)
            Canvas { gc, size in
                for step in 0...10 {
                    let x = 0.5 + (size.width - 1) * CGFloat(step) / 10
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: 0))
                    tick.addLine(to: CGPoint(x: x, y: step % 5 == 0 ? size.height : size.height / 2))
                    gc.stroke(tick, with: .color(Butter.text3), lineWidth: 1)
                }
            }
            .frame(height: 6)
        }
        .padding(.top, 3)
        .accessibilityHidden(true)
    }
}

struct HistoryChart: View {
    let values: [Int]
    let limit: Int
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 10)).foregroundStyle(Butter.text3)
            Chart {
                ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                    LineMark(x: .value("t", i), y: .value("%", v))
                        .foregroundStyle(Butter.butter).lineStyle(StrokeStyle(lineWidth: 1.6))
                }
                RuleMark(y: .value("limit", limit)).foregroundStyle(Butter.text3).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            .chartYScale(domain: 0...100)
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: [0, 50, 100]) { _ in AxisValueLabel().font(.system(size: 9)) } }
            .frame(height: 70)
        }
    }
}
