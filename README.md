# Деплой Docker-образов с помощью Ansible

[![hexlet-check](https://github.com/AleksVedenyev/devops-engineer-from-scratch-project-76/actions/workflows/hexlet-check.yml/badge.svg)](https://github.com/AleksVedenyev/devops-engineer-from-scratch-project-76/actions)

Автоматизация раскатывания контейнеризированного приложения на кластер машин в облаке

Учебный проект Хекслета: https://ru.hexlet.io/programs/devops-engineer-from-scratch
Как это должно работать: https://asciinema.org/a/v4evn7XjCdou7Yh71IG0ljb0W

## Задеплоенное приложение

Redmine: https://aleks-devops.ru

## Что делает проект

Два сервера в Yandex Cloud за балансировщиком. `playbook.yml` применяется ко всем хостам (`hosts: all`), задачи разделены тегами:

- `setup` — подготовка серверов:
  - `geerlingguy.pip` — устанавливает `pip` и Python-модуль `docker`;
  - `monitoring` — устанавливает агент Datadog на группу `webservers` и настраивает `http_check`.
- `deploy` — роль `deploy`: создаёт `.env` из шаблона, проверяет, что `redmine_port` совпадает с `redmine_balancer_port`, скачивает образ Redmine, запускает контейнер и проверяет, что приложение отвечает.

## Требования

На локальной машине:

- Python 3 и Ansible (`ansible-core` 2.15 или новее);
- `make`;
- SSH-ключ для доступа к серверам.

На серверах:

- Ubuntu;
- пользователь `deploy` с правами `sudo`;
- открытый SSH-доступ (порт 22) с вашей машины.

## Подготовка

### 1. Установите Ansible

```bash
python3 -m pip install --user ansible
ansible --version
```

### 2. Настройте SSH-доступ

Публичный ключ должен быть добавлен на оба сервера (например, при создании ВМ в Yandex Cloud). Убедитесь, что приватный ключ доступен SSH-агенту:

```bash
ssh-add ~/.ssh/<имя_вашего_ключа>
```

Проверьте подключение к каждому серверу:

```bash
ssh deploy@<IP_сервера>
```

### 3. Заполните инвентарь

Файл `inventory.yml` описывает группу `webservers` и два сервера:

```yaml
webservers:
  hosts:
    app_server1:
      ansible_host: <IP первого сервера>
      ansible_user: deploy
    app_server2:
      ansible_host: <IP второго сервера>
      ansible_user: deploy
```

Укажите актуальные внешние IP-адреса ваших ВМ из консоли Yandex Cloud.

### 4. Настройте Ansible Vault

Все секреты хранятся в зашифрованном файле `group_vars/webservers/vault.yml`.

1. Создайте файл с паролем от Vault из примера и впишите в него пароль от БД:

   ```bash
   cp vault-password-file.example vault-password-file
   ```

   Файл `vault-password-file` не коммитится в git, путь к нему указан в `ansible.cfg` (`vault_password_file`).

   Содержимое файла:

   ```yaml
   vault_db_password: <пароль пользователя БД>
   vault_secret_key_base: <случайная строка, например из `openssl rand -hex 64`>
   vault_datadog_api_key: <API-ключ Datadog>
   ```

   `vault_secret_key_base` должен быть одинаковым на всех серверах, иначе сессии пользователей будут слетать при переключении балансировщика между серверами.

Работа с секретами:

```bash
make vault-view     # просмотр
make vault-edit     # редактирование
```

## Запуск

### Установка ролей и коллекций

```bash
make requirements
```

### Проверка доступности серверов

```bash
make test
```

В ответ каждый сервер должен вернуть `pong`.

### Подготовка серверов

Только задачи с тегом `setup`:

```bash
make prepare
```

### Деплой приложения

Только задачи с тегом `deploy`:

```bash
make deploy
```

Дополнительные параметры `ansible-playbook` передаются через `ANSIBLE_ARGS`:

```bash
make deploy ANSIBLE_ARGS="-e app_release=release-3"
```

Повторный запуск идемпотентен: если переменные не менялись, контейнер не пересоздаётся.

## Выпуск изменения

Выпуск — это запуск той же команды деплоя с новыми значениями переменных. Образ Redmine при выпуске не меняется (при старте он может применить миграции БД, откат на старый образ к изменённой схеме небезопасен), меняется метка `app_release`.

1. Измените `app_release` в `group_vars/webservers/vars.yml` (например, `release-1` → `release-2`) и закоммитьте изменение.
2. Выполните деплой:

   ```bash
   make deploy
   ```

   После запуска контейнера плейбук сверяет образ и метку `app_release` с переменными на каждом сервере. При расхождении деплой завершается ошибкой.

3. Проверьте приложение снаружи:

   ```bash
   make check APP_URL=https://aleks-devops.ru
   ```

   Скрипт `scripts/check-release.sh` запрашивает `<APP_URL>/login` (до 12 попыток с паузой 5 секунд, таймаут запроса 5 секунд), проверяет сертификат и завершается с кодом 0 только при ответе HTTP 200. Без `APP_URL` команда завершается ошибкой.

## Мониторинг

Агент Datadog устанавливается ролью `monitoring` вместе с задачами `setup` (`make prepare`) и только на группу `webservers`. Настройки — в `group_vars/webservers/vars.yml`: `datadog_api_key` (берётся из `vault_datadog_api_key`), `datadog_site`, `datadog_checks`.

`http_check` на каждом сервере проверяет:

- `http://localhost:<redmine_port>/login` — приложение на самом сервере;
- `https://<app_domain>/login` — доступность через балансировщик.

## Порты и неудачный выпуск

- `redmine_port` — внешний порт контейнера на сервере;
- `redmine_balancer_port` — порт цели балансировщика.

Значения должны совпадать. Перед запуском контейнера роль `deploy` это проверяет и при расхождении останавливает деплой. Восстановление после сбоя — `make deploy` без переопределения порта.

Разбор учебного сбоя (`make deploy ANSIBLE_ARGS='-e redmine_port=3000'`): [operations/release-incident.md](operations/release-incident.md).

## Балансировщик

Настраивается в консоли Yandex Cloud:

- целевая группа: оба сервера, порт `80`;
- обработчик HTTPS: порт `443`, сертификат для домена, бэкенд — целевая группа;
- DNS-запись домена указывает на IP балансировщика.

## Проверка

Приложение на каждом сервере:

```bash
curl -I http://89.169.156.107
```

Подключение к БД: в логах контейнера не должно быть ошибок подключения.

```bash
ssh deploy@<IP_сервера> "sudo docker logs redmine --tail 50"
```

Через балансировщик: https://aleks-devops.ru
