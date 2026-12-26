# Продакшн-середовище Linux (ROADMAP 9.3)

Каталог `deploy/` містить готову конфігурацію для запуску SAN ANDREAS RP
як системної служби Linux з автоматичним резервним копіюванням і ротацією
логів.

## Склад

| Файл | Призначення |
| --- | --- |
| `omp-server.service` | Шаблон systemd-юніта: автоперезапуск, `LimitNOFILE=65535`, пісочниця. |
| `backup_mysql.sh` | Дамп БД `mysqldump --single-transaction --quick \| gzip`, зберігання 14 діб. |
| `prune_audit_logs.sh` | Порційне очищення `audit_logs` старше 90 діб. |
| `sarp.cron` | Cron-завдання: резервна копія кожні 6 годин, очищення аудиту щодня. |
| `logrotate-sarp` | Ротація `log.txt`, `logs/*.log`, `scriptfiles/audit_fallback.log` (14 днів). |
| `install_devops.sh` | Ідемпотентне встановлення всього переліченого. |

## Швидке встановлення

```bash
cd /opt/san-andreas-rp
sudo ./deploy/install_devops.sh
```

Скрипт:

1. Створює системного користувача `sarp` (якщо його ще немає).
2. Створює `logs/` та `scriptfiles/backups/` із правами `sarp:sarp`.
3. Підставляє реальні шляхи у шаблони та встановлює:
   * `/etc/systemd/system/omp-server.service`;
   * `/etc/cron.d/sarp`;
   * `/etc/logrotate.d/sarp`.
4. Виконує `systemctl daemon-reload`, вмикає та перезапускає службу.

Перевизначення шляхів:

```bash
sudo SARP_DIR=/srv/sarp SARP_USER=omp ./deploy/install_devops.sh
```

## Перевірка

```bash
systemctl status omp-server.service
systemctl show omp-server.service -p LimitNOFILE
journalctl -u omp-server.service -n 100 --no-pager
sudo logrotate -d /etc/logrotate.d/sarp
sudo -u sarp /opt/san-andreas-rp/deploy/backup_mysql.sh
ls -lh /opt/san-andreas-rp/scriptfiles/backups/
```

Очікувані результати:

* `LimitNOFILE=65535`;
* служба перезапускається автоматично у разі падіння (`Restart=always`);
* у `scriptfiles/backups/` з'являється архів `sarp_<db>_<timestamp>.sql.gz`;
* архіви старше 14 діб видаляються автоматично;
* `log.txt` та логи компонентів ротуються щодня з `copytruncate`
  (зупиняти сервер не потрібно).

## Змінні середовища

Скрипти читають `.env` із кореня сервера (файл уже виключено з Git).
Додаткові параметри:

| Змінна | За замовчуванням | Призначення |
| --- | --- | --- |
| `SARP_ENV_FILE` | `<server>/.env` | Шлях до файлу з доступами до БД. |
| `SARP_BACKUP_DIR` | `<server>/scriptfiles/backups` | Каталог архівів. |
| `SARP_BACKUP_RETENTION_DAYS` | `14` | Термін зберігання дампів. |
| `SARP_AUDIT_RETENTION_DAYS` | `90` | Термін зберігання записів `audit_logs`. |
| `SARP_AUDIT_DELETE_BATCH` | `5000` | Розмір порції видалення аудиту. |

## Вимоги

* systemd 240+ (підтримує `StandardOutput=append:`);
* MySQL/MariaDB із клієнтськими утилітами `mysqldump` і `mysql`;
* `flock` (пакет `util-linux`);
* вільний простір під архіви БД (рекомендується окремий диск або LVM).
