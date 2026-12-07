# Alpha.5 / Альфа.5

English: Adds **Cast this PC** to the main window so the existing receiver list, local-IP lookup and display selector are accessible without the tray. Passed the full Windows/per-user release gates. This release does not fix reverse Mac-to-Windows discovery or reported jerky playback; current field checks fail discovery/resolution on the Mac and show hardware H.264 initialization failure with software fallback on Windows. See the latest [field status](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.md).

Русский: Кнопка **«Трансляция с ПК»** добавлена в главное окно: список приёмников, поиск по IP и выбор дисплея доступны без трея. Полные проверки Windows и установки для пользователя прошли. Этот выпуск не исправляет обратное обнаружение Mac → Windows и рывки: текущая аппаратная проверка обнаружения/разрешения службы на Mac не проходит, а Windows переходит на программный H.264 после ошибки аппаратного кодировщика. См. [результаты проверок](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.ru.md).

# English

Alpha.4 adds local IPv4 receiver discovery when multicast discovery cannot join a network interface, plus English/Russian app language selection. The installer language is the initial default; later app selection is saved.

One Windows x64 EXE, installed for the current user without administrator rights or UAC elevation. Run Setup normally. Pairplay installs in `%LOCALAPPDATA%\Programs\Pairplay`, creates a personal Start menu shortcut, and bundles the full Microsoft WebView2 Runtime installer plus the self-contained sender and native receiver. WebView2 is installed without elevation when absent. Windows 11 22H2+ x64 with Media Foundation is required.

This version includes the coauthor's offline packaging, source integrity, installation/reinstallation and uninstall checks. Publication is gated on the full Windows build and installer tests with a medium-integrity normal-user token, administrator group disabled and machine-registry writes denied. Source archives, licenses, build records and SHA-256 checksums accompany the EXE.

No display driver is bundled or installed. Mirroring uses an existing display. Windows desktop extension requires an already available second physical or virtual display. Creating a new virtual monitor still requires a system driver installed separately by an administrator. Pairplay does not change firewall or security policy; existing network restrictions may block discovery or receiving.

Experimental alpha: the installer itself is unsigned. Clean Windows 11 offline/missing-WebView2 installation and physical Mac/iPhone playback have not been accepted on hardware. Successful sender writes do not prove rendered playback. Sender video is SDR, 30 fps, without audio. WebView2 is shared by applications and is retained on uninstall.

# Русский

Alpha.4 добавляет поиск приёмника по локальному IPv4, когда multicast-поиск не может подключиться к сетевому интерфейсу, и выбор русского/английского языка приложения. Начальный язык задаётся установщиком; последующий выбор в приложении сохраняется.

Один EXE для Windows x64: установка только для текущего пользователя, без прав администратора и запроса UAC. Запускайте установщик обычным способом. Программа устанавливается в `%LOCALAPPDATA%\Programs\Pairplay` и создаёт личный ярлык в меню «Пуск». Включены полный установщик Microsoft WebView2 Runtime, автономный отправитель и нативный приёмник. При отсутствии WebView2 он устанавливается без повышения прав. Требуется Windows 11 22H2+ x64 с Media Foundation.

Включены правки соавтора: автономная упаковка, проверка целостности исходников, установка, переустановка и удаление. Публикация выполняется только после полной Windows-сборки и проверок установки с обычным пользовательским токеном среднего уровня целостности, отключёнными административными привилегиями и запретом записи в системный реестр. Вместе с EXE опубликованы исходники, лицензии, сведения о сборке и контрольные суммы SHA-256.

Драйвер дисплея не включён и не устанавливается. Дублирование использует существующий экран. Расширение рабочего стола Windows требует уже доступного второго физического или виртуального экрана. Для создания нового виртуального монитора нужен системный драйвер, отдельно установленный администратором. Pairplay не меняет брандмауэр или политики безопасности: ограничения сети могут блокировать поиск устройств и приём.

Экспериментальная alpha: сам установщик не подписан. Установка на чистой Windows 11 без интернета/без WebView2 и воспроизведение на физических Mac/iPhone ещё не прошли аппаратную приёмку. Успешная отправка пакетов не доказывает отображение изображения. Отправитель передаёт SDR-видео, 30 кадров/с, без звука. Общая среда WebView2 сохраняется после удаления Pairplay.
