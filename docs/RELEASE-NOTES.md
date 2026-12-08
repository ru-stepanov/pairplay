# English

Alpha.6 fixes hardware H.264 encoder selection after an activation failure. Pairplay now tries the next ranked hardware candidate before falling back to software, and releases candidate/constructor resources on failure. On the local Windows hardware, NVIDIA activation failed with 0x8000FFFF; Intel Quick Sync then encoded 90/90 synthetic 1920x1080 frames at 30 fps. This is a hardware encoder test, not a new Mac playback acceptance. End-to-end smoothness remains to be checked.

The main window retains Cast this PC, receiver search, explicit local-IP lookup and display selection. Installation remains one Windows x64 EXE for the current user without administrator rights. No display driver or firewall/security change is included. Source, license notices, build receipts and SHA-256 files accompany the EXE.

Known limits: reverse Mac-to-Windows discovery is unresolved in the field environment; software fallback remains if every encoder fails activation; failures during media setup/runtime are not repaired by this change. The sender has no audio. Extension needs an already configured second display. Setup is unsigned; clean offline Windows without WebView2 is untested. See the [verification record](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.md).

# Русский

Alpha.6 исправляет выбор аппаратного H.264-кодировщика после ошибки активации. Pairplay проверяет следующего аппаратного кандидата перед переходом на процессор и освобождает ссылки/ресурсы при отказе. На этом Windows активация NVIDIA завершилась ошибкой 0x8000FFFF; Intel Quick Sync затем закодировал 90/90 синтетических кадров 1920×1080 при 30 кадрах/с. Это проверка аппаратного кодировщика, а не новая аппаратная приёмка воспроизведения на Mac. Итоговую плавность ещё нужно проверить.

В главном окне сохраняются «Трансляция с ПК», поиск приёмников, ввод локального IP и выбор дисплея. Установка — один EXE Windows x64 для текущего пользователя без прав администратора. Драйверы и правила брандмауэра/безопасности не меняются. Рядом с EXE опубликованы исходники, лицензии, сведения о сборке и SHA-256.

Ограничения: обратное обнаружение Mac → Windows в полевой среде не исправлено; если все аппаратные кодировщики отказывают при активации, сохраняется программный вариант. Сбои настройки формата или выполнения этим изменением не исправляются. Отправка без звука; расширение требует уже настроенного второго дисплея. Установщик не подписан, чистая Windows без сети и WebView2 не проверена. См. [результаты проверок](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.ru.md).
