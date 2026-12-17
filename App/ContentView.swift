import SwiftUI
import Charts

struct ContentView: View {
    @EnvironmentObject var m: BatteryModel
    @ObservedObject private var updater = Updater.shared
    @State private var showDetails: Bool

    private let p = Palette.butter
    private var L: AppLanguage { m.config.language }

    init(expanded: Bool = false) {
        _showDetails = State(initialValue: expanded)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header.padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 4)
            if let app = m.conflictingApp {
                notice(L.t("\(app) is running. Quit it, the two apps will fight each other.",
                           "Запущен \(app). Закройте его, два приложения будут мешать друг другу."))
            }
            if let e = m.helperError ?? (m.helperRunning ? m.status?.error : nil) { notice(e) }
            if !m.helperRunning || m.helperOutdated { Card { helperSection } }
            Card { batterySection }
            SectionLabel(text: L.t("Charge limit", "Лимит заряда")).padding(.leading, 16).padding(.top, 6)
            Card { limitSection }
            Card { statsSection }
            if let release = updater.available {
                Button(updater.state == .installing ? L.t("Updating…", "Обновление…")
                       : L.t("Update to \(release.version)", "Обновить до \(release.version)"), action: updater.install)
                    .buttonStyle(AccentButtonStyle(filled: true))
                    .disabled(updater.state == .installing)
                    .frame(maxWidth: .infinity)
            }
            HStack(spacing: 8) {
                FooterButton(title: L.t("Settings", "Настройки"), systemImage: "gearshape") { SettingsWindow.shared.show(model: m) }
                FooterButton(title: L.t("Quit", "Выйти"), systemImage: "power") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .padding(.top, 4)
        }
        .padding(p.windowInset)
        .frame(width: 380)
        .foregroundStyle(p.text)
        .background(p.background.opacity(1 - m.transparency))
        .background(WindowRounder(radius: p.windowRadius))
        .environment(\.liquidGlass, m.liquidGlass)
        .environment(\.surfaceOpacity, 1 - m.transparency)
        .preferredColorScheme(.dark)
        .onAppear { m.setVisible(true) }
        .onDisappear { m.setVisible(false) }
    }

    private var header: some View {
        HStack(spacing: 10) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon).resizable().frame(width: 34, height: 34)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("Buttery").font(.system(size: 15, weight: .bold))
                Text(L.t("Battery charge limiter", "Лимит заряда батареи")).font(.system(size: 11)).foregroundStyle(p.text3)
            }
            Spacer()
            Toggle(L.t("Charge control", "Управление зарядкой"), isOn: $m.config.enabled)
                .toggleStyle(PillToggleStyle())
                .disabled(!m.helperRunning)
                .opacity(m.helperRunning ? 1 : 0.4)
                .help(L.t("Charge control", "Управление зарядкой"))
        }
    }

    private var batterySection: some View {
        let pct = m.info?.percent ?? 0
        let tint = p.tint(for: m.state)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(pct)").font(p.number(52)).tracking(-2).monospacedDigit()
                    .contentTransition(.numericText())
                Text("%").font(p.number(22)).foregroundStyle(p.text3).padding(.leading, 2)
                if m.info?.isCharging == true {
                    Image(systemName: "bolt.fill").font(.system(size: 15)).foregroundStyle(p.accent).padding(.leading, 8)
                        .accessibilityLabel(L.t("Charging", "Заряжается"))
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 4) {
                    if m.state != .system {
                        HStack(spacing: 6) {
                            Circle().fill(tint).frame(width: 6, height: 6)
                            Text(m.state.title(L)).font(.system(size: 12, weight: .semibold))
                                .lineLimit(1).minimumScaleFactor(0.75)
                        }
                    }
                    if let t = timeText { Text(t).font(p.number(11)).foregroundStyle(p.text3) }
                }
            }
            BatteryBar(percent: pct, limit: m.config.enabled ? m.config.limit : nil,
                       sailFloor: m.config.sailing && m.config.enabled ? m.config.limit - m.config.sailingRange : nil,
                       tint: tint)
            Text(m.stateDetail).font(.system(size: 12)).foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
    }

    private var timeText: String? {
        guard let i = m.info else { return nil }
        let mins = i.isCharging ? i.timeToFull : (i.externalConnected ? nil : i.timeToEmpty)
        guard let mins else { return nil }
        let time = String(format: "%d:%02d", mins / 60, mins % 60)
        return i.isCharging ? L.t("full in \(time)", "до полной \(time)") : L.t("\(time) left", "осталось \(time)")
    }

    private var limitSection: some View {
        VStack(spacing: 14) {
            VStack(spacing: 10) {
                HStack {
                    Text(L.t("Stop charging at", "Остановить зарядку на")).font(.system(size: 13, weight: .medium))
                    Spacer()
                    Text("\(m.config.limit)%").font(p.number(13)).monospacedDigit().foregroundStyle(p.accent)
                }
                LevelSlider(title: L.t("Charge limit", "Лимит заряда"), value: Double(m.config.limit), range: 20...100, step: 1) {
                    m.config.limit = Int($0)
                }
                CapsuleRow(items: [50, 60, 70, 80, 90, 100].map { v in
                    CapsuleItem(id: "\(v)", title: "\(v)", active: m.config.limit == v) { m.config.limit = v }
                })
            }
            .disabled(!m.config.enabled)
            .opacity(m.config.enabled ? 1 : 0.4)
            Divider1(inset: 0)
            CapsuleRow(items: [
                CapsuleItem(id: "top", title: L.t("To 100%", "До 100%"), icon: "battery.100", active: m.config.topUp,
                            help: L.t("Charge to 100% once (e.g. before a trip)", "Однократно зарядить до 100% (например, перед поездкой)")) { m.toggleTopUp() },
                CapsuleItem(id: "dis", title: L.t("Discharge", "Разрядить"), icon: "battery.25", active: m.dischargeActive,
                            help: L.t("Run on battery until the charge drops to the limit, even when plugged in", "Работать от батареи, пока заряд не опустится до лимита, даже если зарядка подключена")) { m.toggleDischarge() },
                CapsuleItem(id: "cal", title: L.t("Calibrate", "Калибровка"), icon: "gauge.medium", active: m.calibrationActive,
                            help: L.t("Discharge to 15% → charge to 100% → 1 hour at 100% → discharge to limit. Keep the charger connected.", "Разряд до 15% → заряд до 100% → час на 100% → разряд до лимита. Держите зарядку подключённой.")) { m.toggleCalibration() }
            ])
            .disabled(!m.helperRunning)
            .opacity(m.helperRunning ? 1 : 0.4)
        }
        .padding(16)
    }

    private var statsSection: some View {
        VStack(spacing: 0) {
            if let i = m.info {
                Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 14) {
                    GridRow {
                        Stat(title: L.t("Health", "Здоровье"), value: String(format: "%.0f%%", i.health * 100),
                             color: i.health > 0.7 ? p.text : p.danger)
                        Stat(title: L.t("Cycles", "Циклы"), value: "\(i.cycleCount)", sub: L.t("of \(i.designCycles)", "из \(i.designCycles)"))
                        Stat(title: L.t("Temp", "Темп."), value: i.temperature.map { String(format: "%.1f°", $0) } ?? "—",
                             color: (i.temperature ?? 0) > 40 ? p.danger : p.text)
                    }
                    GridRow {
                        Stat(title: L.t("Battery", "Батарея"), value: String(format: L.t("%+.1f W", "%+.1f Вт"), i.batteryPower))
                        Stat(title: L.t("From AC", "От сети"), value: i.externalConnected ? String(format: L.t("%.1f W", "%.1f Вт"), i.systemPowerIn ?? 0) : "—",
                             sub: i.adapterWatts.map { L.t("\($0) W adapter", "адаптер \($0) Вт") })
                        Stat(title: L.t("Voltage", "Напряжение"), value: String(format: L.t("%.2f V", "%.2f В"), i.voltage))
                    }
                }
                .padding(16)
            }
            if showDetails, let i = m.info {
                Divider1()
                VStack(alignment: .leading, spacing: 6) {
                    detail(L.t("Capacity", "Ёмкость"), "\(i.nominalCapacity) / \(i.designCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Remaining", "Осталось"), "\(i.remainingCapacity) " + L.t("mAh", "мА·ч"))
                    detail(L.t("Current", "Ток"), String(format: L.t("%.2f A", "%.2f А"), i.amperage))
                    if let s = i.systemLoad { detail(L.t("Mac power draw", "Потребление Mac"), String(format: L.t("%.1f W", "%.1f Вт"), s)) }
                    detail(L.t("Charge key", "Ключ зарядки"), m.status?.chargeKey ?? (m.status?.holdViaAdapter == true || m.status?.adapterKey != nil ? L.t("none, holding via adapter", "нет, удержание через адаптер") : "—"))
                    detail(L.t("Adapter key", "Ключ адаптера"), m.status?.adapterKey ?? "—")
                    if let h = m.status?.history, h.count > 2 {
                        HistoryChart(values: h, limit: m.config.limit,
                                     title: L.t("Charge over the last \(max(1, h.count * 5 / 60)) h", "Заряд за последние \(max(1, h.count * 5 / 60)) ч"))
                            .padding(.top, 6)
                    }
                }
                .padding(16)
            }
            Divider1()
            Button { withAnimation(.easeOut(duration: 0.18)) { showDetails.toggle() } } label: {
                HStack(spacing: 6) {
                    Text(showDetails ? L.t("Hide details", "Скрыть подробности") : L.t("Details", "Подробнее"))
                        .font(.system(size: 12, weight: .medium))
                    Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(showDetails ? 180 : 0))
                }
                .foregroundStyle(p.text2)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func detail(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).foregroundStyle(p.text3)
            Spacer()
            Text(v).foregroundStyle(p.text2).monospacedDigit()
        }
        .font(.system(size: 12))
    }

    private var helperSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(m.helperOutdated ? L.t("Helper is outdated", "Помощник устарел") : L.t("Helper required", "Нужен помощник"),
                  systemImage: "lock.shield")
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(p.accent)
            Text(m.helperOutdated
                 ? L.t("Update the background service to match this app version.", "Обновите фоновую службу до версии этого приложения.")
                 : L.t("A background service with admin rights controls charging via the SMC and keeps working when the app is closed.", "Фоновая служба с правами администратора управляет зарядкой через SMC и работает, даже когда приложение закрыто."))
                .font(.system(size: 11)).foregroundStyle(p.text3).fixedSize(horizontal: false, vertical: true)
            Button(m.busy ? L.t("Installing…", "Устанавливаю…") : (m.helperOutdated ? L.t("Update", "Обновить") : L.t("Install", "Установить"))) { m.installHelper() }
                .buttonStyle(AccentButtonStyle(filled: true)).disabled(m.busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private func notice(_ text: String) -> some View {
        Card {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(p.danger)
                Text(text).font(.system(size: 11)).foregroundStyle(p.text2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
    }
}

struct Stat: View {
    let title: String
    let value: String
    var sub: String? = nil
    var color: Color? = nil
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            SectionLabel(text: title).lineLimit(1)
            Text(value).font(p.number(16)).monospacedDigit().foregroundStyle(color ?? p.text)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(sub ?? " ").font(.system(size: 10)).foregroundStyle(p.text3).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct BatteryBar: View {
    let percent: Int
    let limit: Int?
    let sailFloor: Int?
    let tint: Color
    @Environment(\.palette) private var p

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(p.track).frame(height: 10)
                if let sailFloor, let limit, sailFloor < limit {
                    Capsule().fill(p.accent.opacity(0.28))
                        .frame(width: w * CGFloat(limit - sailFloor) / 100, height: 10)
                        .offset(x: w * CGFloat(sailFloor) / 100)
                }
                Capsule().fill(tint).frame(width: max(10, w * CGFloat(percent) / 100), height: 10)
                    .animation(.easeOut(duration: 0.25), value: percent)
                if let limit, limit < 100 {
                    Capsule().fill(p.text).frame(width: 3, height: 20)
                        .offset(x: w * CGFloat(limit) / 100 - 1.5)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}

struct HistoryChart: View {
    let values: [Int]
    let limit: Int
    let title: String
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 11)).foregroundStyle(p.text3)
            Chart {
                ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                    LineMark(x: .value("t", i), y: .value("%", v))
                        .foregroundStyle(p.accent).lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                }
                RuleMark(y: .value("limit", limit)).foregroundStyle(p.text3).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            .chartYScale(domain: 0...100)
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: [0, 50, 100]) { _ in AxisValueLabel().font(.system(size: 9)).foregroundStyle(p.text3) } }
            .frame(height: 70)
        }
    }
}
