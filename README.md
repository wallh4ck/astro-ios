# astro-ios

Репозиторий iOS-проектов ASTRO. Каждый проект живёт в отдельной ветке, готовые сборки публикуются в [Releases](../../releases).

## Проекты

| Проект | Ветка | Версия |
| --- | --- | --- |
| [Pulse](#pulse) | [`pulse`](../../tree/pulse) | [1.0.0](../../releases/tag/v1.0.0) |

---

## Pulse

HUD-оверлей с системной статистикой для **rootless iOS 16**. Показывает выбранные показатели поверх интерфейса и включается кнопкой **Pulse** в Пункте управления.

<p align="center">
  <img src="assets/pulse-hud.jpg" width="300" alt="Оверлей Pulse">
  <img src="assets/pulse-settings.jpg" width="300" alt="Настройки Pulse">
</p>

### Возможности

- FPS и время кадра
- Загрузка CPU
- Температура
- Память приложения
- Термостатус
- Заряд батареи
- Отдельные переключатели для каждого блока
- Шесть позиций оверлея
- Масштаб 0.6×–2.0×
- Шесть цветовых схем: Neon Green, Cyberpunk, Ice Blue, Sunset, Monochrome, Matrix
- Настройки на русском
- Изменения применяются без перезапуска приложений

### Установка

1. Скачай `com.astro.pulse_1.0.0_iphoneos-arm64.deb` из [релиза 1.0.0](../../releases/tag/v1.0.0).
2. Установи через Sileo, Zebra или Filza.
3. Открой **Настройки → Tweaks → Pulse** и включи оверлей.
4. Если кнопки **Pulse** нет в Пункте управления: Настройки → Пункт управления → добавь Pulse.

**Требования:** rootless iOS 16+, ElleKit / mobilesubstrate, PreferenceLoader, CCSupport.

### Сборка

```sh
make        # соберёт dist/com.astro.pulse_<версия>_iphoneos-arm64.deb
```

Нужны `clang` с iOS SDK, `lld`, `ldid` и `dpkg-deb`. По умолчанию используются `/opt/sdks/iPhoneOS16.5.sdk` и `/opt/tools/ldid`; пути можно переопределить:

```sh
make SDK=/path/to/sdk LDID=/path/to/ldid
```

### Структура проекта

```
src/         Исходники твика, модуля Пункта управления и настроек
resources/   Плисты, иконки и ресурсы бандлов
DEBIAN/      Метаданные пакета
dist/        Собранный .deb
```

---

`main` — базовая ветка репозитория. Для нового проекта создай отдельную ветку от `main`.
