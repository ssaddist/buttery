<p align="center">
  <img src="docs/icon.png" width="160" alt="Buttery icon">
</p>

<h1 align="center">Buttery</h1>

<p align="center">
  Battery charge limiter for the macOS menu bar.<br>
  Ограничитель заряда батареи в строке меню macOS.
</p>

<p align="center">
  <a href="https://github.com/ssaddist/buttery/releases"><strong>Download</strong></a>
  &nbsp;·&nbsp;
  <a href="#english">English</a>
  &nbsp;·&nbsp;
  <a href="#russian">Русский</a>
  &nbsp;·&nbsp;
  <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/screenshot-light.png" width="320" alt="Buttery in light appearance">
  &nbsp;&nbsp;
  <img src="docs/screenshot.png" width="320" alt="Buttery in dark appearance">
</p>

---

<a id="english"></a>

## English

A battery wears out faster when it sits at 100% all the time. Buttery stops charging at the limit you set and starts again once the charge drops. It also shows what’s going on inside the battery.

> **macOS 27:** on some Macs the firmware no longer lets apps stop charging. Buttery can then hold the limit only by disabling the adapter, so the Mac runs on battery and recharges around the limit. To have the Mac run from the adapter while the battery rests, use the built-in setting: System Settings → Battery → the ⓘ button next to Charging → Charge Limit (80–100%), and turn off the switch at the top of Buttery.

### Features

| | |
| --- | --- |
| **Charge limit** | Anywhere from 20 to 100%. |
| **Sailing** | No recharging until the charge falls N% below the limit. |
| **Discharge** | Runs on battery down to the limit while the charger stays connected, by button or automatically. |
| **To 100%** | One full charge. The limit returns after you unplug the charged Mac. |
| **Calibration** | 15% → 100% → one hour at 100% → back to the limit. |
| **Protection** | Pauses charging when the battery is hot. You choose what happens during sleep. |
| **MagSafe** | Orange while charging, green at the limit, a blink on reaching it, off at night. |
| **Battery details** | Health, cycles, temperature, capacity, current, voltage, power and a 24-hour chart. |

Notifications, English and Russian interface, light and dark appearance that follows the system.

### Requirements

- Apple Silicon Mac.
- macOS 14 or later.
- Xcode or Command Line Tools to build.

### Install

Download the DMG from [Releases](https://github.com/ssaddist/buttery/releases) and drag Buttery to Applications. The app isn’t signed with a developer certificate, so macOS blocks it the first time. Open System Settings → Privacy & Security and click **Open Anyway**.

To build from source:

```bash
git clone https://github.com/ssaddist/buttery.git && cd buttery && ./build.sh --install
```

Other modes: `./build.sh` (build only), `--dmg` (installer image), `--test` (tests only), `--icon` (recompile the icon, needs Xcode 26+).

On first launch, click **Install** and enter your password. This installs the `butteryd` background service, which needs root to control charging.

After you update the app, it asks you to **Update** the service.

Turn off Optimized Battery Charging in System Settings → Battery. Don't run Buttery alongside AlDente or other charge limiters.

<details>
<summary><strong>How it works</strong></summary>
<br>

The app saves settings to `/Users/Shared/Buttery/config.json`. Every 2–5 seconds the `butteryd` service reads them, decides whether the Mac should charge, and writes the SMC keys:

| Task              | Keys                     |
| ----------------- | ------------------------ |
| stop charging     | `CHTE`, `CH0B` / `CH0C`  |
| disable adapter   | `CHIE`, `CH0I`, `CH0J`   |
| MagSafe light     | `ACLC`                   |

If the firmware can't stop charging, the service holds the limit by disabling the adapter.

The service writes its status to `/Library/Application Support/Buttery/` and its log to `/var/log/butteryd.log`. To check its status without root:

```bash
/Applications/Buttery.app/Contents/Resources/butteryd --status
```

Code layout: `App/` is the interface, `Daemon/` the service, `Shared/Policy.swift` the charging logic, `Tests/` the tests. The icon source is `Resources/AppIcon.icon` (Icon Composer).

</details>

### Uninstall

At the bottom of the window, click **Service running → Remove helper**. Then delete the app and the `/Users/Shared/Buttery` folder.

### Disclaimer

> **Warning:** Apple provides no official way to control charging. Buttery writes to the SMC directly, and a macOS update may break it. Use at your own risk. If the service is stopped or removed, macOS takes back control of charging.

Not affiliated with Apple or AlDente.

### License

[MIT](LICENSE) © 2026 Aleksandr Kholin

---

<a id="russian"></a>

## Русский

Батарея изнашивается быстрее, если постоянно держать её на 100%. Buttery останавливает зарядку на заданном лимите и снова включает её, когда заряд опустится. Ещё он показывает, что происходит с аккумулятором.

> **macOS 27:** на части Mac прошивка больше не даёт приложениям запретить зарядку. Тогда Buttery удерживает лимит только отключением адаптера: Mac работает от батареи и подзаряжается около лимита. Чтобы Mac работал от сети, а аккумулятор отдыхал, используйте системную настройку: «Системные настройки» → «Аккумулятор» → кнопка ⓘ у пункта «Зарядка» → «Лимит зарядки» (80–100%). Тумблер вверху Buttery при этом выключите.

### Возможности

| | |
| --- | --- |
| **Лимит заряда** | Любой от 20 до 100%. |
| **Плавание** | Не подзаряжает, пока заряд не упадёт на N% ниже лимита. |
| **Разряд** | Работает от батареи до лимита, не отключая зарядку: по кнопке или сам. |
| **До 100%** | Одна полная зарядка. Лимит вернётся, когда отключите заряженный Mac. |
| **Калибровка** | 15% → 100% → час на 100% → обратно к лимиту. |
| **Защита** | Ставит зарядку на паузу, когда батарея горячая. Поведение во сне настраивается. |
| **MagSafe** | Оранжевый при зарядке, зелёный на лимите, мигает при достижении, гаснет ночью. |
| **Об аккумуляторе** | Здоровье, циклы, температура, ёмкость, ток, напряжение, мощность и график за 24 часа. |

Уведомления, английский и русский интерфейс, светлая и тёмная темы вслед за системой.

### Требования

- Mac на Apple Silicon.
- macOS 14 или новее.
- Для сборки нужны Xcode или Command Line Tools.

### Установка

Скачайте DMG из [Releases](https://github.com/ssaddist/buttery/releases) и перетащите Buttery в «Программы». Приложение не подписано сертификатом разработчика, поэтому в первый раз macOS его заблокирует. Откройте «Системные настройки» → «Конфиденциальность и безопасность» и нажмите **«Всё равно открыть»**.

Сборка из исходников:

```bash
git clone https://github.com/ssaddist/buttery.git && cd buttery && ./build.sh --install
```

Другие режимы: `./build.sh` (только сборка), `--dmg` (установочный образ), `--test` (только тесты), `--icon` (пересобрать иконку, нужен Xcode 26+).

При первом запуске нажмите **Install** и введите пароль: так устанавливается фоновая служба `butteryd`. Ей нужны права root, чтобы управлять зарядкой.

После обновления приложения оно попросит обновить и службу (**Update**).

«Оптимизированную зарядку» в настройках батареи лучше выключить. Не запускайте Buttery вместе с AlDente или другими ограничителями заряда.

<details>
<summary><strong>Как это работает</strong></summary>
<br>

Приложение записывает настройки в `/Users/Shared/Buttery/config.json`. Служба `butteryd` раз в 2–5 секунд читает их, решает, нужно ли заряжать, и пишет ключи SMC:

| Задача               | Ключи                    |
| -------------------- | ------------------------ |
| запрет зарядки       | `CHTE`, `CH0B` / `CH0C`  |
| отключение адаптера  | `CHIE`, `CH0I`, `CH0J`   |
| светодиод MagSafe    | `ACLC`                   |

Если прошивка не позволяет запретить зарядку, лимит держится через отключение адаптера.

Состояние службы она сама записывает в `/Library/Application Support/Buttery/`, а журнал — в `/var/log/butteryd.log`. Посмотреть состояние без прав root:

```bash
/Applications/Buttery.app/Contents/Resources/butteryd --status
```

Код: `App/` — интерфейс, `Daemon/` — служба, `Shared/Policy.swift` — логика зарядки, `Tests/` — тесты. Исходник иконки — `Resources/AppIcon.icon` (Icon Composer).

</details>

### Удаление

Внизу окна нажмите **Service running → Remove helper**. Потом удалите приложение и папку `/Users/Shared/Buttery`.

### Предупреждение

> **Внимание:** Apple не предоставляет официального способа управлять зарядкой. Buttery пишет напрямую в SMC, и после обновления macOS это может перестать работать. Используйте на свой риск. Если служба остановлена или удалена, зарядкой снова управляет macOS.

Проект не связан ни с Apple, ни с AlDente.

### Лицензия

[MIT](LICENSE) © 2026 Александр Холин
