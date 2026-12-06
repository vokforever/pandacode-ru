# Как отправить наработки автору PandaCode

Уже создано:

- окно 14″: issue [#652](https://github.com/aicodeking/pandacode/issues/652), PR [#654](https://github.com/aicodeking/pandacode/pull/654);
- русификация отдельным каталогом: issue [#653](https://github.com/aicodeking/pandacode/issues/653);
- пакет: [vokforever/pandacode-ru](https://github.com/vokforever/pandacode-ru), релиз [ru-v0.3.175](https://github.com/vokforever/pandacode-ru/releases/tag/ru-v0.3.175).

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

## 4. Ссылки с уже заполненной формой

Эти ссылки открывают GitHub «New issue» с готовым заголовком и текстом. Останется
прочитать, приложить скриншот (для бага) и нажать **Create**.

- Окно на 14″: [открыть форму](https://github.com/aicodeking/pandacode/issues/new?title=Main%20window%20opens%20at%201440%C3%97940%20and%20does%20not%20fit%20a%201280%C3%97720%20laptop%20screen&body=On%20a%2014-inch%201920%C3%971080%20laptop%20at%20150%25%20scaling%20the%20logical%20screen%20is%201280%C3%97720.%20PandaCode%200.3.173%20opens%20its%20main%20window%20at%20the%20default%201440%C3%97940%2C%20so%20the%20right%20and%20bottom%20edges%20are%20off-screen.%0A%0AWorkaround%3A%20a%20KDE%20KWin%20window%20rule%20forces%201280%C3%97672%20at%200%2C0%3A%0A%60%60%60ini%0A%5Bpandacode-fit%5D%0ADescription%3DPandaCode%20fit%20screen%0Aposition%3D0%2C0%0Apositionrule%3D3%0Asize%3D1280%2C672%0Asizerule%3D3%0Atypes%3D1%0Awmclass%3D%5BPp%5Dandacode%0Awmclasscomplete%3Dfalse%0Awmclassmatch%3D3%0A%60%60%60%0A%0ASuggestion%3A%20after%20the%20main%20window%20is%20created%2C%20compare%20its%20outer%20size%20with%20monitor.work_area%28%29%3B%20if%20it%20does%20not%20fit%2C%20maximize%20once%20%28or%20clamp%20and%20center%29.%20I%20have%20a%20small%20patch%20and%20two%20unit%20tests%20for%20the%20pure%20size%20check%20and%20can%20open%20a%20PR.%0A%0AVersion%3A%200.3.173%0AOS%3A%20CachyOS%20%28Arch-based%29%2C%20KDE%20Plasma%206%20Wayland%2C%201920%C3%971080%20at%20150%25%20%281280%C3%97720%20logical%29%2C%20x86_64%0AScreenshot%20attached.)
- Пакет русификации: [открыть форму](https://github.com/aicodeking/pandacode/issues/new?title=Russian%20language%20pack%20as%20a%20separate%20catalog%20%28split%20from%20%23176%29&body=PR%20%23176%20proves%20the%20i18n%20design%20but%20bundles%20the%20runtime%2C%2014%20catalogs%20and%20mobile%20changes%20in%20one%20154-file%20branch%20that%20no%20longer%20merges%20with%20main.%20A%20single%20language%20cannot%20be%20reviewed%2C%20shipped%20or%20updated%20independently.%20Russian%20is%20one%20of%20the%20machine-translated%20catalogs%3B%20native%20review%20is%20hard%20while%20it%20is%20buried%20in%20the%20big%20PR.%0A%0AProposal%3A%0A1.%20Land%20the%20language-agnostic%20core%20from%20%23176%20first%3A%20t%28%29%20with%20English-as-key%2C%20locale%20resolution%2C%20the%20language%20setting%2C%20and%20the%20guardrail%20test.%20No%20catalogs.%0A2.%20Ship%20each%20full%20catalog%20as%20its%20own%20package/PR.%20Start%20with%20Russian%20%28ru%29%2C%20then%20the%20hand-checked%20Chinese/English%20variants.%0A3.%20Allow%20an%20external%20catalog%20at%20~/.local/share/ai.pandacode.desktop/locales/%3Clocale%3E.json%20%28read%20by%20Rust%2C%20passed%20to%20the%20webview%29%20so%20a%20language%20pack%20can%20be%20updated%20without%20an%20app%20release.%20English%20stays%20the%20fallback%3B%20CSP%20is%20unaffected.%0A4.%20If%20%23637/%23642%20grows%20a%20JS%20hook%2C%20the%20same%20catalog%20can%20load%20as%20a%20local%20extension%20instead%20of%20a%20rebuild.%0A%0AI%20maintain%20a%20standalone%20Russian%20package%20%28pandacode-ru%29%20with%20a%20DOM%20overlay%20and%20~3%2C200%20translated%20UI%20strings%20as%20a%20stopgap.%20It%20needs%20no%20upstream%20changes%20today%20and%20builds%20an%20AppImage%20from%20any%20tag.%20I%20am%20ready%20to%20move%20its%20reviewed%20strings%20into%20the%20upstream%20ru%20catalog%20once%20the%20core%20is%20split%2C%20and%20to%20help%20review%20the%20Russian%20entries%20in%20%23176.)
