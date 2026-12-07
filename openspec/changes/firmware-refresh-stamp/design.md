# Design: firmware-refresh-stamp

## Context

- `lib/dangonix/dangonix.sh`, `cmd_firmware`: `fwupdmgr refresh --force >&2
  || [ "$?" -eq 2 ] || warn "fwupdmgr refresh failed"`, потім безумовно
  `touch "$stamp"` і `refreshed=true`.
- `firmware` — read-команда (таблиця команд), без `--dry`-плану; вивід —
  `finish` з jq-шаблоном тексту.
- Тестової обв'язки для `firmware` немає; `fwupdmgr` підміняється в `PATH`.

## Goals / Non-Goals

**Goals:**
- Збій refresh не оновлює stamp і не звітує «refreshed».
- Вивід розрізняє «оновлено», «свіже (до 24 год)» і «збій».

**Non-Goals:**
- Exit-код при збої (лишається 0: пристрої показуються, збій — warning).
- `firmware update`, `security`-перевірка firmware.

## Decisions

### D1. Успіх — exit 0 або 2
fwupdmgr повертає 2, коли метадані вже свіжі; це теж успіх, як і зараз.

### D2. Нове поле `refreshFailed`, `refreshed` не змінює значення
Додаткове bool-поле не ламає наявних споживачів `--json` (у репо їх немає)
і дає текстовому шаблону третій стан. Відкинуто: замінити `refreshed` на
рядок `refresh: done|fresh|failed` — зміна типу поля без потреби.

## Risks / Trade-offs

- [Без мережі кожен запуск `dangonix firmware` пробує refresh і чекає на
  таймаут fwupd] → так і задумано: свіжість метаданих важливіша; `--refresh`
  поведінки не змінює.

## Migration Plan

Після merge — `dangonix switch` (CLI у хості). Відкат — `git revert`.
