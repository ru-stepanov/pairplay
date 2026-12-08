# English

Alpha.7 includes the hardware activation retry from alpha.6 and reduces allocation-related pauses in the hardware capture path by reusing a bounded set of NV12 buffers. Buffers are cleared on return; only the logical frame bytes reach Media Foundation.

On the local Windows hardware, a matched 20-second capture comparison encoded 602 frames in both runs. Generation-2 collections fell from 200 to 0, CPU time from 3.375 to 2.312 seconds, and gaps over 50 ms from 19 to 5. The 95th-percentile output gap stayed near 47 ms. End-to-end smoothness remains unaccepted: the user saw little change with activation retry alone; a later metrics session was refused by the Mac at pair-pin-start with HTTP 400.

The main window exposes Cast this PC, receiver search, local-IP lookup and display selection. Setup is one Windows x64 EXE, per user, without elevation, drivers or firewall changes. Corresponding source, licenses, build records and SHA-256 accompany it.

Reverse Mac-to-Windows discovery remains unresolved. Windows resolved the fresh native receiver's SRV/TXT and IPv4/IPv6 on Wi-Fi; the Mac did not resolve either the normal or explicit Wi-Fi-only service. Source diagnosis is ongoing; no speculative network-policy bypass was added. Other limits: sender has no audio; extension needs an existing second display; setup is unsigned; clean offline/missing-WebView2 installation remains untested. See the [verification record](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.md).

# Русский

Alpha.7 включает повторную попытку активации кодировщика из alpha.6 и уменьшает паузы из-за выделения памяти при аппаратном захвате: NV12-буферы повторно используются в ограниченном пуле. Возвращаемые буферы очищаются, в Media Foundation передаются только байты одного кадра.

На этом Windows сопоставимое сравнение захвата за 20 секунд дало 602 кадра в обоих запусках. Полные сборки памяти сократились с 200 до 0, процессорное время — с 3,375 до 2,312 с, интервалы свыше 50 мс — с 19 до 5. 95-й процентиль интервала остался около 47 мс. Плавность на Mac ещё не принята: после одного исправления активации пользователь почти не заметил улучшения, а следующий сеанс измерений Mac отклонил с HTTP 400 на pair-pin-start.

В главном окне доступны «Трансляция с ПК», поиск, локальный IP и выбор дисплея. Установка — один EXE Windows x64 для текущего пользователя, без повышения прав, драйверов и изменений брандмауэра. Рядом опубликованы исходники, лицензии, сведения о сборке и SHA-256.

Обратное обнаружение Mac → Windows не исправлено. Windows полностью разрешал SRV/TXT и IPv4/IPv6 свежего приёмника на Wi-Fi; Mac не разрешил ни обычную службу, ни службу, явно зарегистрированную только на Wi-Fi. Диагностика продолжается; предположительных обходов сетевой политики не добавлено. Другие ограничения: отправка без звука; расширение требует второго настроенного экрана; установщик не подписан; чистая установка без сети/WebView2 не проверена. См. [результаты проверок](https://github.com/ru-stepanov/pairplay/blob/main/docs/STATUS.ru.md).
