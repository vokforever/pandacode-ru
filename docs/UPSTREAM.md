# Как отправить наработки автору PandaCode

Автор: [aicodeking/pandacode](https://github.com/aicodeking/pandacode).
Ваш GitHub-аккаунт: [vokforever](https://github.com/vokforever) (в Chromium вы
в него уже вошли). `gh` CLI и SSH-ключ GitHub на этой машине не настроены,
поэтому ниже — путь через веб-интерфейс; для кода можно и обычный `git` + fork.

## 1. Наработка «окно под 14″»

Это не CSS, а правило KDE KWin `pandacode-fit`: позиция 0,0, размер 1280×672,
класс `pandacode`. Оно компенсирует дефолтное окно PandaCode 1440×940, которое
не влезает в логические 1280×720 (14″ 1920×1080 при масштабе 150%).

Правильный upstream-фикс — зажимать стартовое окно в рабочую область монитора.
Правило KWin — полезный workaround для отчёта, но не код приложения.

### Куда

https://github.com/aicodeking/pandacode/issues/new?template=bug_report.yml

### Готовый текст (английский, можно вставлять как есть)

**What happened?**

On a 14-inch laptop with a 1920×1080 panel at 150% scaling the logical screen is
1280×720. PandaCode opens its main window at the default 1440×940, so the right
and bottom edges are off-screen. I work around it with a KWin window rule that
forces 1280×672 at 0,0. The app itself is usable at that size.

**Steps to reproduce**

1. Use a 1280×720 logical desktop (14″ 1920×1080 at 150%).
2. Start PandaCode 0.3.173 with a clean window state.
3. Observe the main window at 1440×940: part of it is outside the work area.

**PandaCode version**

0.3.173

**Operating system**

Linux

**OS version and architecture**

CachyOS (Arch-based), KDE Plasma 6 Wayland, 1920×1080 at 150% (1280×720 logical),
x86_64

**Logs or screenshots**

KWin rule used as a workaround (`~/.config/kwinrulesrc`):

```ini
[pandacode-fit]
Description=PandaCode fit screen
position=0,0
positionrule=3
size=1280,672
sizerule=3
types=1
wmclass=[Pp]andacode
wmclasscomplete=false
wmclassmatch=3
```

Suggested fix: after the main window is created, clamp its outer size to
`monitor.work_area()` (minus panels) and center it, respecting the configured
`minWidth`/`minHeight`. Sketch for `install_main_window` in `src-tauri/src/lib.rs`:

```rust
fn fit_main_window(window: &tauri::WebviewWindow) {
    let Ok(Some(monitor)) = window.current_monitor() else { return };
    let area = monitor.work_area();
    let scale = monitor.scale_factor();
    let Ok(size) = window.outer_size() else { return };
    if size.width <= area.size.width && size.height <= area.size.height { return; }
    let width = (area.size.width as f64 / scale).min(size.width as f64 / scale);
    let height = (area.size.height as f64 / scale).min(size.height as f64 / scale);
    let _ = window.set_size(tauri::LogicalSize::new(width, height));
    let _ = window.center();
}
```

Attach a screenshot of the app at 1280×672. In the GitHub form, drag the PNG into
the “Logs or screenshots” box.

## 2. Пакет русификации

В upstream уже есть issue #189 «Interface localization» и PR #176 с 14 языками.
PR большой (154 файла, ~60 тыс. строк), не влит и конфликтует с текущим main.
Поэтому отдельный пакет лучше предлагать не как «ещё один форк», а как
**разделение i18n-ядра и каталогов**.

### Куда

https://github.com/aicodeking/pandacode/issues/new?template=feature_request.yml

### Готовый текст (английский)

**What problem would this solve?**

PR #176 proves the i18n design but bundles the runtime, 14 catalogs and mobile
changes in one 154-file branch that no longer merges with main. A single
language cannot be reviewed, shipped or updated independently. Russian is one of
the machine-translated catalogs; native review is hard while it is buried in the
big PR.

**Proposed solution**

Split localization into a small core and separate catalogs:

1. Land the language-agnostic core from #176 first: `t()` with English-as-key,
   locale resolution, the language setting, and the guardrail test. No catalogs.
2. Ship each full catalog as its own package/PR. Start with Russian (`ru`), then
   the hand-checked Chinese/English variants.
3. Allow an external catalog at
   `~/.local/share/ai.pandacode.desktop/locales/<locale>.json` (read by Rust,
   passed to the webview) so a language pack can be updated without an app
   release. English stays the fallback; CSP is unaffected because the file is
   read natively.
4. If the user-extension work in #637/#642 grows a JS hook, the same catalog can
   be loaded as a local extension instead of a rebuild.

I maintain a standalone Russian package (`pandacode-ru`) with a DOM overlay and
a 3,100-string dictionary as a stopgap. It needs no upstream changes today and
builds an AppImage from any tag. I am ready to move its reviewed strings into
the upstream `ru` catalog once the core is split, and to help review the Russian
entries in #176.

**Alternatives considered**

- Rebase #176 as one 14-language PR: repeated conflicts, no per-language review.
- Fork and carry the whole i18n diff: every upstream release replaces it.
- Runtime DOM translation only: works now, but native tray/menu strings stay
  English and quality is lower than source-level `t()`.

**Contributing**

- [x] I would like to work on this myself.

### Если хотите сразу PR, а не issue

1. Откройте https://github.com/aicodeking/pandacode и нажмите **Fork**
   (создастся `https://github.com/vokforever/pandacode`).
2. Локально:
   ```sh
   git clone https://github.com/vokforever/pandacode.git
   cd pandacode
   git remote add upstream https://github.com/aicodeking/pandacode.git
   git checkout -b fix/fit-window-to-screen
   # правка src-tauri/src/lib.rs + тест
   git commit -am "fix: fit the main window to the monitor work area"
   git push -u origin fix/fit-window-to-screen
   ```
3. На странице ветки GitHub нажмите **Compare & pull request**, заполните
   шаблон, приложите скриншот.

Для пакета русификации разумнее отдельный репозиторий
`vokforever/pandacode-ru`, а в upstream — issue со ссылкой на него. Так автор
не обязан брать на себя поддержку DOM-оверлея, но видит готовый словарь и
предложение по каталогам.

## 3. Что я могу сделать сам

- Подготовить патч `fit_main_window` и прогнать `cargo check`/`clippy`.
- Открыть issue в браузере (вы уже вошли как `vokforever`) — но публикация
  будет от вашего имени, поэтому нужно ваше «да».
- Собрать и проверить RU AppImage, выложить его в ваш репозиторий.
