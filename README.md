<h1 align="center">🚀 Headless Telemt для OpenWrt</h1>

<p align="center">
  Легковесные пакеты бинарников <b>Telegram MTProxy</b> для OpenWrt 24.10 и 25.12<br/>
  <i>Собрано из официального репозитория <code>telemt/telemt</code> и адаптировано для реального использования на OpenWrt</i>
</p>

<blockquote>
<p><b>Telemt 3.5.16-r4: парный пререлиз / paired pre-release</b> · <a href="https://github.com/Medvedolog/telemt_owrt/releases/tag/telemt-3.5.16-r4">Core</a> · <a href="https://github.com/Medvedolog/luci-app-telemt/releases/tag/telemt-3.5.16-r4">LuCI</a>.</p>
<p>Только APK без релизной подписи, Core для <code>aarch64_cortex-a53</code>; сверяйте SHA-256 по приложенным <code>SHA256SUMS</code>. Ставьте одинаковую ревизию Core и LuCI. Комплект проверен на Redmi AX6000 с OpenWrt 25.12.6 за HAProxy: применение без изменений, горячее управление пользователями и правила WAN (<a href="https://github.com/Medvedolog/luci-app-telemt/issues/46#issuecomment-7937622789">отчёт</a>). IPK и Core для других архитектур в r4 отсутствуют; долгий прогон не проводился. В LuCI сохранена надпись <code>TEST</code> из проверенного пакета.</p>
<p><b>Подписанный тестовый RC1 / signed test RC1</b> (<code>3.5.16-r1</code>): <a href="https://github.com/Medvedolog/telemt_owrt/releases/tag/3.5.16-rc1">Core</a> · <a href="https://github.com/Medvedolog/luci-app-telemt/releases/tag/3.5.16-rc1">LuCI</a>. Отдельный выпуск: IPK для OpenWrt 24.10 и APK для 25.12. Пометка GitHub Latest не делает RC1 стабильным. Перед установкой сохраните <code>/etc/config/telemt</code> и подготовьте откат.</p>
<p><small>r4 is an unsigned APK-only pair, field-tested on the AX6000 setup above; no IPK or other Core architectures. Signed packages for 24.10 and 25.12 remain available in RC1. Configuration: UCI → generated TOML → procd.</small></p>
</blockquote>

<p align="center">
  <a href="#overview">Обзор</a> •
  <a href="#whats-included">Что внутри</a> •
  <a href="#why-this-build-exists">Зачем нужна эта сборка</a> •
  <a href="#build-pipeline">Процесс сборки</a> •
  <a href="#openwrt-specific-work">Специфика OpenWrt</a> •
  <a href="#packages">Пакеты</a> •
  <a href="#installation">Установка</a> •
  <a href="#notes">Примечания</a>
</p>

<hr/>

<h2 id="overview">📦 Обзор</h2>

<p>
Этот репозиторий предоставляет <b>легковесную сборку без графического интерфейса (headless), ориентированную на OpenWrt</b>, на базе <a href="https://github.com/telemt/telemt">официального telemt</a>, упакованную в форматы <b>IPK</b> и <b>APK</b> для современных платформ OpenWrt.
</p>

<p>
Цель проста: взять официальный Rust-демон (апстрим), скомпилировать его в компактном виде под <b>aarch64 musl</b> и поставлять вместе с <b>нативным слоем OpenWrt (init.d + конфигурация UCI)</b>, который реально соответствует поведению последних версий telemt в продакшене.
</p>

<p>
Это не форк логики самого демона. Бинарник компилируется из <b>официального исходного кода</b>. Основные доработки касаются <b>упаковки, интеграции с init, генерации конфигурации, логики перезагрузки (reload) и эргономики работы в среде OpenWrt</b>.
</p>

<hr/>

<h2 id="whats-included">🧩 Что внутри</h2>

<ul>
  <li>✅ <b>Официальный бинарник telemt</b>, собранный из <code>telemt/telemt</code></li>
  <li>✅ <b>Оптимизированная aarch64-musl</b> релизная сборка для OpenWrt</li>
  <li>✅ <b>Сжатый через UPX</b> бинарник для уменьшения размера</li>
  <li>✅ <b>Сервис OpenWrt init.d</b>, адаптированный под текущее поведение демона telemt</li>
  <li>✅ <b>Конфигурация UCI по умолчанию</b> для интеграции с OpenWrt</li>
  <li>✅ Пакеты <b>IPK</b> для стандартной установки в OpenWrt</li>
  <li>✅ Пакеты <b>APK</b> для сред OpenWrt с поддержкой пакетного менеджера apk</li>
</ul>

<hr/>

<h2 id="why-this-build-exists">🛠️ Зачем нужна эта сборка</h2>

<p>
Последние релизы telemt претерпели значительные изменения в структуре рантайма, расположении API, поведении middle-прокси, семантике горячей перезагрузки (hot-reload) и требованиях к конфигурации.
</p>

<p>
Из-за этого старая логика сервисов OpenWrt перестала справляться. Простой подход «закинуть бинарник в <code>/usr/bin</code> и оставить старые init-скрипты» начал вызывать практические проблемы, такие как:
</p>

<ul>
  <li>⚠️ устаревшие подходы при генерации конфигов</li>
  <li>⚠️ рассинхрон между состоянием LuCI/UCI и сгенерированным TOML</li>
  <li>⚠️ пограничные случаи при перезапуске/перезагрузке (reload/restart)</li>
  <li>⚠️ состояние гонки (race conditions) при неатомарной замене конфигов</li>
  <li>⚠️ поведение при остановке/перезапуске сервиса, которое было слишком «оптимистичным» для загруженных роутеров</li>
  <li>⚠️ потеря совместимости с рантайм-моделью нового бинарника</li>
</ul>

<p>
Данная сборка решает проблемы именно на этом уровне.
</p>

<hr/>

<h2 id="openwrt-specific-work">🧠 Специфика OpenWrt</h2>

<p>
Главная работа в этом проекте заключается не в «изменении внутренностей telemt», а в <b>переписывании интеграции сервиса под OpenWrt, чтобы она соответствовала новым версиям telemt</b>.
</p>

<h3>1. Переработанная логика init.d</h3>

<p>
Скрипт инициализации был переписан для лучшей совместимости с актуальными релизами telemt:
</p>

<ul>
  <li>✅ более чистая интеграция с procd</li>
  <li>✅ более безопасное управление жизненным циклом сервиса</li>
  <li>✅ явный путь генерации TOML</li>
  <li>✅ удобное для OpenWrt расположение файлов времени выполнения</li>
  <li>✅ корректная обработка портов API / метрик / листенеров</li>
  <li>✅ совместимость с новыми полями конфигурации telemt и требованиями рантайма</li>
</ul>

<h3>2. Атомарное обновление конфигурации</h3>

<p>
Особое внимание было уделено поведению при замене конфигурации.
В OpenWrt telemt может отслеживать свой рабочий TOML-файл, и неатомарное пересоздание файла может привести к кратковременным окнам, когда файл отсутствует. Это недопустимо на работающем роутере.
</p>

<p>
Логика сервиса была скорректирована таким образом, чтобы запись конфигурации выполнялась в стиле <b>атомарной замены</b>, минимизируя состояние гонки во время процессов reload/restart.
</p>

<h3>3. Улучшенная логика reload (перезагрузки)</h3>

<p>
Новый бинарник более серьезно поддерживает рабочие процессы, связанные с горячей перезагрузкой (hot-reload), поэтому слой сервиса был соответствующе адаптирован.
Цель — избежать ненужных полных перезапусков (hard restart), когда меняются только динамические параметры, при этом сохраняя жесткий перезапуск, когда этого действительно требуют базовые настройки.
</p>

<h3>4. Реальные ограничения OpenWrt</h3>

<p>
Этот пакет создан для <b>домашних роутеров</b>, а не для обычных серверов.
Это означает, что все решения принимаются с учетом:
</p>

<ul>
  <li>📉 ограниченного объема ОЗУ (RAM)</li>
  <li>📦 ограниченного места на флеш-памяти</li>
  <li>⚙️ окружения BusyBox / ash</li>
  <li>🔁 управления сервисами через procd</li>
  <li>🌐 реалий NAT / WAN / проброса портов</li>
  <li>🧪 практических рабочих процессов администрирования роутера под root</li>
</ul>

<hr/>

<h2 id="build-pipeline">🏗️ Процесс сборки</h2>

<p>
Бинарник компилируется напрямую из официального upstream-репозитория:
</p>

<pre><code>telemt/telemt</code></pre>

<p>
Пайплайн GitHub Actions выполняет следующие шаги:
</p>

<ol>
  <li>Получение целевого тега или ветки</li>
  <li>Чекаут этого репозитория с пакетами</li>
  <li>Чекаут исходников апстрима <code>telemt/telemt</code></li>
  <li>Установка стабильного тулчейна Rust</li>
  <li>Кросс-компиляция под <code>aarch64-unknown-linux-musl</code></li>
  <li>Сборка с настройками релиза, ориентированными на минимальный размер</li>
  <li>Сжатие итогового бинарника с помощью <b>UPX</b></li>
  <li>Добавление видимого маркера версии в бинарник</li>
  <li>Проверка контрактов (<code>tools/check-sources.sh</code>) и подтверждение sha256 upstream-бинарника x86_64</li>
  <li>Сборка IPK (24.10) и APKv3 (25.12) через <b>owfeed</b> из одного staged tree, проверка установки на реальном OpenWrt (<code>owlab</code>)</li>
  <li>Подпись пакетов и manifest и публикация в GitHub Releases — см. <a href="RELEASING.md">RELEASING.md</a></li>
</ol>

<h3>Параметры релизного профиля Rust</h3>

<p>
Бинарник намеренно собирается в компактном виде:
</p>

<ul>
  <li><code>opt-level = z</code> 📉</li>
  <li><code>lto = true</code> 🔗</li>
  <li><code>codegen-units = 1</code> 🧱</li>
  <li><code>panic = abort</code> 💥</li>
  <li><code>strip = true</code> ✂️</li>
</ul>

<p>
Это позволяет сделать демон компактным и удобным для роутеров, при этом используя официальное дерево исходников.
</p>

<hr/>

<h2 id="packages">📁 Пакеты</h2>

<p>
Результаты сборки включают:
</p>

<ul>
  <li><code>telemt_&lt;version&gt;-rN_&lt;arch&gt;.ipk</code> — OpenWrt 24.10, архитектуры <code>aarch64_generic</code>, <code>aarch64_cortex-a53</code>, <code>x86_64</code></li>
  <li><code>telemt-&lt;version&gt;-rN_&lt;arch&gt;.apk</code> — OpenWrt 25.12, те же архитектуры</li>
  <li><code>manifest.txt</code> и подписи</li>
</ul>

<p>
Эти пакеты содержат:
</p>

<ul>
  <li><code>/usr/bin/telemt</code></li>
  <li><code>/etc/init.d/telemt</code></li>
  <li><code>/etc/config/telemt</code></li>
</ul>

<hr/>

<h2 id="installation">📥 Установка</h2>

<h3>IPK</h3>

<pre><code>opkg install ./telemt_&lt;version&gt;-rN_aarch64_generic.ipk</code></pre>

<h3>APK</h3>

<pre><code>apk add --allow-untrusted ./telemt-&lt;version&gt;-rN_&lt;arch&gt;.apk</code></pre>

<p>
Пакеты подписаны ключами автора (<code>keys/</code>), поэтому для установки файлом на 25.12 нужен <code>--allow-untrusted</code>. Файлы берите из <a href="https://github.com/Medvedolog/telemt_owrt/releases">Releases</a>; ключи и подпись манифеста описаны в <a href="RELEASING.md">RELEASING.md</a>.
</p>

<h3>Управление сервисом</h3>

<pre><code>/etc/init.d/telemt enable
/etc/init.d/telemt start
/etc/init.d/telemt restart
/etc/init.d/telemt stop</code></pre>

<hr/>

<h2 id="notes">📝 Примечания</h2>

<ul>
  <li>ℹ️ Этот репозиторий сфокусирован на <b>Headless-пакете демона</b> (без GUI)</li>
  <li>ℹ️ Интеграция с LuCI поставляется отдельно</li>
  <li>ℹ️ Сам бинарник берется из <b>официального upstream-репозитория telemt</b></li>
  <li>ℹ️ Основная ценность сборки для OpenWrt заключается в <b>интеграции сервиса, упаковке и среде выполнения</b></li>
</ul>

<p>
Если вам нужен веб-интерфейс, установите сопутствующее приложение LuCI отдельно.
</p>

<hr/>

<h2>🎯 Философия проекта</h2>

<p>
Оставлять демона в апстриме.<br/>
Делать пакет легковесным.<br/>
Обеспечивать правильную интеграцию с OpenWrt.
</p>

<p>
В этом и заключается весь смысл данной сборки.
</p>

<hr/>

<p align="center">
  Сделано для роутеров OpenWrt 🧭<br/>
  Собрано из официальных исходников telemt ⚙️<br/>
  Упаковано для практического применения 📦
</p>

<br/>

---

### 📋 English Summary
**Headless Telemt for OpenWrt** is a highly optimized, headless packaging of the official Telegram MTProxy daemon (`telemt`) designed specifically for OpenWrt routers. Rather than forking the core binary, this project compiles the upstream Rust code for `aarch64-musl` with aggressive size optimizations (UPX, `opt-level=z`, `lto=true`) and pairs it with a completely rewritten `init.d` and UCI configuration layer. This custom integration solves real-world router issues like atomic config generation, safe hot-reloading, `procd` supervision, and memory constraints. The output includes ready-to-install IPK and APK packages. (Note: The LuCI WebUI is not included and must be installed as a separate module).

**Test packages:** [r4 Core](https://github.com/Medvedolog/telemt_owrt/releases/tag/telemt-3.5.16-r4) + [r4 LuCI](https://github.com/Medvedolog/luci-app-telemt/releases/tag/telemt-3.5.16-r4) for the AX6000/OpenWrt 25.12.6 configuration described above. For signed IPK/APK and other listed architectures, use [RC1 Core](https://github.com/Medvedolog/telemt_owrt/releases/tag/3.5.16-rc1) + [RC1 LuCI](https://github.com/Medvedolog/luci-app-telemt/releases/tag/3.5.16-rc1). See [CHANGELOG.md](CHANGELOG.md) for older revisions.
