# Практическая работа № 3 — Кластеризация и отказоустойчивость PostgreSQL

**Дисциплина:** Базы данных  
**Индивидуальный вариант № 2:** Нарушение сетевого соединения  
**Выполнил:** Зиннатуллин Д. А., ИВТ-ЦТКС-203М

## 1. Цель работы

Развернуть два экземпляра PostgreSQL, настроить физическую потоковую репликацию, проверить согласованность данных и исследовать поведение кластера при остановке резервного узла, нарушении сетевого соединения и отказе основного узла с ручным переключением.

## 2. Архитектура

Используются PostgreSQL 16, Docker и Docker Compose. Каждый узел имеет собственный постоянный том данных. Контейнеры взаимодействуют через сеть `practice3_net`.

```mermaid
flowchart LR
    C[Клиент / psql] -->|SELECT, INSERT, UPDATE, DELETE| P[Primary: pg-primary]
    C -->|SELECT| R[Replica: pg-replica]
    P -->|Потоковая передача WAL| R
    P --- PV[(primary_data)]
    R --- RV[(replica_data)]
```

| Параметр | Primary | Replica |
|---|---|---|
| Сервис Compose | `primary` | `replica` |
| Контейнер | `pg-primary` | `pg-replica` |
| Адрес для клиента | `127.0.0.1:5433` | `127.0.0.1:5434` |
| Внутренний порт | 5432 | 5432 |
| Том | `primary_data` | `replica_data` |
| Режим до переключения | Чтение и запись | Только чтение |
| База данных | `practice3` | `practice3` |

Репликация асинхронная: Primary подтверждает транзакции после локального сохранения WAL, не ожидая подтверждения Replica (`synchronous_commit=local`, список синхронных реплик пуст). Это сохраняет доступность записи при временной недоступности Replica, но допускает потерю последних подтверждённых транзакций при аварийном отказе Primary.

Два контейнера на одном компьютере моделируют отказы отдельных узлов, но не обеспечивают защиту от отказа самого компьютера. Автоматический failover и автоматическое переключение клиентов не реализованы.

## 3. Структура проекта

```text
practice_3/
├── config/
│   ├── init-primary.sh
│   └── init-replica.sh
├── scripts/
│   └── monitor.bat
├── sql/
│   ├── init.sql
│   ├── seed.sql
│   ├── check_data.sql
│   ├── check_join.sql
│   ├── monitoring/
│   │   ├── monitor_primary.sql
│   │   └── monitor_replica.sql
│   └── experiments/
│       ├── test_insert.sql
│       ├── test_update.sql
│       ├── test_delete.sql
│       ├── check_test_employee.sql
│       ├── replica_failure_insert.sql
│       ├── replica_failure_check.sql
│       ├── network_failure_insert.sql
│       ├── network_failure_check.sql
│       └── failover_insert.sql
├── .env.example
├── .gitattributes
├── .gitignore
├── docker-compose.yml
└── README.md
```


## 4. Запуск с нуля

### Требования

- Docker Desktop с запущенным Linux-движком (Windows/WSL2) либо Docker Engine;
- Docker Compose v2 или новее;
- свободные локальные порты 5433 и 5434.

Команды ниже рассчитаны на Windows CMD и выполняются из корня проекта. Используются стандартные имена контейнеров, пользователя и БД из `.env.example`. При изменении этих имён необходимо адаптировать команды и `scripts/monitor.bat`.

```cmd
docker --version
docker compose version
copy .env.example .env
notepad .env
```

Задайте собственные учебные пароли `POSTGRES_PASSWORD` и `REPLICATION_PASSWORD`. Не публикуйте `.env`. Для shell-скриптов используются окончания строк LF.

> **Важно:** обычный запуск ниже предназначен для нового стенда либо штатного кластера, в котором роли не менялись. После promotion нельзя запускать старый Primary вместе с новым. См. раздел 9.

```cmd
docker compose config --quiet
docker compose up -d
docker compose ps -a
```

При первом запуске с пустыми томами автоматически создаются пользователь репликации, правило доступа в `pg_hba.conf`, тестовая схема и данные. После готовности Primary резервный узел получает базовую копию посредством `pg_basebackup -R -X stream` и начинает получать WAL. При повторном штатном запуске инициализация существующих томов не выполняется заново.

При ошибках запуска:

```cmd
docker logs --tail 50 pg-primary
docker logs --tail 50 pg-replica
```

Статус `healthy` означает готовность PostgreSQL принимать подключения, но сам по себе не подтверждает наличие репликации.

## 5. Тестовая база и проверка репликации

Предметная область — управление сотрудниками и проектами организации.

| Таблица | Назначение | Начальное число строк |
|---|---|---:|
| `departments` | Отделы | 5 |
| `positions` | Должности | 10 |
| `employees` | Сотрудники | 200 |
| `projects` | Проекты | 25 |
| `employee_projects` | Связь сотрудников с проектами | 400 |
| **Итого** | | **640** |

Схема создаётся файлом `sql/init.sql`, данные генерируются файлом `sql/seed.sql`. В автоматизированной конфигурации не нужно повторно выполнять эти файлы вручную.

```cmd
docker exec -i pg-primary psql -U postgres -d practice3 < sql\check_data.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\check_data.sql
docker exec -i pg-primary psql -U postgres -d practice3 < sql\check_join.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\check_join.sql
```

После синхронизации результаты должны совпадать. Проверка ролей:

```cmd
docker exec pg-primary psql -U postgres -d practice3 -c "SELECT pg_is_in_recovery(); SHOW transaction_read_only;"
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT pg_is_in_recovery(); SHOW transaction_read_only;"
```

На Primary ожидаются `f` и `off`, на Replica — `t` и `on`.

### Мониторинг

```cmd
scripts\monitor.bat
```

Скрипт показывает состояние контейнеров, `pg_stat_replication`, `pg_stat_wal_receiver`, позиции WAL и отставание в байтах. В штатном режиме ожидаются `streaming`, `async`; после полного догоняния отставание составляет 0 байт. При разрыве связи представления могут возвращать 0 строк — это не означает нулевое отставание.

### Проверка INSERT, UPDATE, DELETE

Выполните последовательно (каждый шаг записи — один раз):

```cmd
docker exec -i pg-primary psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\test_insert.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\check_test_employee.sql
docker exec -i pg-replica psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\test_insert.sql
docker exec -i pg-primary psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\test_update.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\check_test_employee.sql
docker exec -i pg-primary psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\test_delete.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\check_test_employee.sql
```

Прямой INSERT на Replica должен завершиться ошибкой `cannot execute INSERT in a read-only transaction`. После UPDATE зарплата тестового сотрудника составляет 120000, после DELETE запись отсутствует. При необходимости повторяйте запросы чтения, пока асинхронная реплика не догонит Primary. Итоговое число сотрудников снова равно 200.

## 6. Эксперимент: остановка Replica

При работающих двух узлах:

```cmd
scripts\monitor.bat
docker compose stop replica
scripts\monitor.bat
docker exec -i pg-primary psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\replica_failure_insert.sql
docker compose start replica
scripts\monitor.bat
docker exec -i pg-primary psql -U postgres -d practice3 < sql\experiments\replica_failure_check.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\replica_failure_check.sql
```

При остановке Replica Primary продолжает принимать запись. После запуска Replica и получения пропущенного WAL на обоих узлах должно быть по 250 сотрудников (690 строк суммарно по таблицам на каждом узле). Повторяйте проверку до совпадения данных. Для восстановления должны оставаться доступными необходимые сегменты WAL; в конфигурации установлено `wal_keep_size=256MB`, что не гарантирует восстановление после произвольно долгого простоя.

## 7. Индивидуальный вариант № 2: нарушение сетевого соединения

Выполняется после эксперимента из раздела 6. В отличие от остановки Replica, оба процесса PostgreSQL продолжают работать.

```cmd
scripts\monitor.bat
docker network disconnect practice3_net pg-replica
docker compose ps -a
docker network inspect practice3_net
docker exec pg-primary psql -U postgres -d practice3 -c "SELECT NOW(), pg_is_in_recovery(), COUNT(*) FROM employees;"
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT NOW(), pg_is_in_recovery(), COUNT(*) FROM employees;"
scripts\monitor.bat
```

Если соединение ещё отображается в статистике, повторите мониторинг после истечения тайм-аутов (в исходном эксперименте — 1 минута).

```cmd
docker exec -i pg-primary psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\network_failure_insert.sql
docker exec -i pg-primary psql -U postgres -d practice3 < sql\experiments\network_failure_check.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\network_failure_check.sql
```

Ожидается 300 сотрудников на Primary и 250 на Replica. Локальное чтение через `docker exec` доступно, поскольку `psql` использует Unix-сокет внутри контейнера.

Для измерения разницы позиций WAL:

```cmd
docker exec pg-primary psql -U postgres -d practice3 -c "SELECT pg_current_wal_lsn();"
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT pg_last_wal_replay_lsn();"
```

Подставьте полученные LSN в `pg_wal_lsn_diff()`. Пример из проведённого эксперимента:

```sql
SELECT pg_wal_lsn_diff('0/307DC10', '0/3073140') AS lag_bytes;
-- 43728
```

Восстановление соединения:

```cmd
docker network connect --alias replica practice3_net pg-replica
scripts\monitor.bat
docker exec -i pg-primary psql -U postgres -d practice3 < sql\experiments\network_failure_check.sql
docker exec -i pg-replica psql -U postgres -d practice3 < sql\experiments\network_failure_check.sql
```

Повторяйте мониторинг и проверку до восстановления `streaming` и появления всех 50 новых записей на Replica. Перезапуск PostgreSQL не требуется.

Потеря сети не доказывает отказ Primary: он может продолжать запись. Повышение Replica без остановки или изоляции старого Primary может вызвать split-brain. Для предотвращения этого в системах высокой доступности используют координацию, кворум и fencing (изоляцию узла от записи).

## 8. Эксперимент: отказ Primary и ручной Failover

Этот эксперимент выполняется последним. До начала убедитесь, что оба узла синхронизированы и нет посторонних операций записи. Зафиксируйте время остановки Primary и первой успешной записи на новом Primary.

```cmd
scripts\monitor.bat
mkdir backups
docker exec pg-primary pg_dump -U postgres -d practice3 -Fp > backups\before_failover.sql
```

Убедитесь, что резервная копия создана без ошибок и не пуста. Затем:

```cmd
echo %date% %time%
docker compose stop primary
echo %date% %time%
docker compose ps -a
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT COUNT(*) FROM employees; SELECT pg_is_in_recovery();"
docker exec -i pg-replica psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\failover_insert.sql
```

Последняя команда должна завершиться ошибкой записи в read-only режиме. Убедитесь, что старый Primary действительно остановлен, и только затем выполните:

```cmd
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT pg_promote(true, 60);"
```

Продолжайте только при результате `t`.

```cmd
docker exec -i pg-replica psql -U postgres -d practice3 -v ON_ERROR_STOP=1 < sql\experiments\failover_insert.sql
echo %date% %time%
docker exec pg-replica psql -U postgres -d practice3 -c "SELECT pg_is_in_recovery(); SHOW transaction_read_only;"
docker exec -i pg-replica psql -U postgres -d practice3 < sql\check_data.sql
docker exec pg-replica pg_dump -U postgres -d practice3 -Fp > backups\after_failover.sql
```

На новом Primary ожидаются `f`, `off`, успешный INSERT и 301 сотрудник (741 строка по всем таблицам при последовательном выполнении экспериментов). Клиентские подключения для записи необходимо вручную перенаправить с порта 5433 на 5434.

Время переключения — наблюдаемый интервал от остановки Primary до первой успешной записи на новом Primary, включая ручные проверки. Это не гарантированный RTO. Точное фактическое значение в имеющемся отчёте не зафиксировано.

## 9. Остановка, восстановление и безопасность

В штатном состоянии, **до promotion**, остановка и повторный запуск с сохранением томов:

```cmd
docker compose stop
docker compose start
```

Проверяйте роли и репликацию после запуска. После failover нельзя выполнять обычный `docker compose up -d` или запускать старый Primary в исходной конфигурации: оба узла могут принимать независимые изменения.

План безопасного возвращения старого узла:

1. Оставить прежний Primary остановленным и исключить запись на него.
2. Сохранить резервные копии данных обоих узлов; определить новый Primary единственным источником актуальных данных.
3. Настроить доступ репликации на новом Primary и подготовить конфигурацию старого узла как Standby с новым источником WAL.
4. Повторно инициализировать старый узел из базовой копии нового Primary (`pg_basebackup -R`) либо использовать `pg_rewind`, если выполнены его предварительные условия. Не запускать старый каталог данных как независимый Primary.
5. Проверить `pg_is_in_recovery()`, состояние `streaming`, согласованность данных и запрет прямой записи на новом Standby. Обновить команды мониторинга и подключения клиентов с учётом новых ролей.

Этот план описывает возвращение узла, а не утверждает, что оно уже выполнено. Для повторной демонстрации можно развернуть отдельный чистый стенд с другими именами контейнеров, портами, сетью и отдельным именем Compose-проекта. Не удаляйте существующие тома с результатами экспериментов. Команда `docker compose down -v` удаляет тома и данные и не предназначена для штатного восстановления.

## 10. Результаты проведённых экспериментов

| Событие | Primary: сотрудники | Replica: сотрудники | Результат |
|---|---:|---:|---|
| Первичное заполнение | 200 | 200 | 640 строк на каждом узле |
| Остановка Replica и запись | 250 | Недоступна | Запись на Primary успешна |
| Восстановление Replica | 250 | 250 | Передача WAL восстановлена |
| Нарушение сети и запись | 300 | 250 | Отставание WAL 43 728 байт |
| Восстановление сети | 300 | 300 | 740 строк на каждом узле |
| Остановка Primary | Недоступен | 300 | SELECT доступен, INSERT запрещён |
| Promotion и первая запись | Остановлен | 301 (новый Primary) | INSERT успешен, 741 строка |

Значения относятся к выполненной последовательности экспериментов, а не к каждому новому развёртыванию. Асинхронная репликация обеспечивает доступность записи при отказе Replica; при отказе Primary запись восстанавливается после ручного переключения. Физическая репликация не заменяет резервное копирование.

## 11. Документация

- [PostgreSQL 16 — High Availability, Load Balancing, and Replication](https://www.postgresql.org/docs/16/high-availability.html)
- [PostgreSQL 16 — Failover](https://www.postgresql.org/docs/16/warm-standby-failover.html)
- [PostgreSQL 16 — pg_basebackup](https://www.postgresql.org/docs/16/app-pgbasebackup.html)
- [PostgreSQL 16 — Monitoring Database Activity](https://www.postgresql.org/docs/16/monitoring-stats.html)
- [Docker Compose](https://docs.docker.com/compose/)
