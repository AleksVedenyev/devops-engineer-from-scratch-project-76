# Деплой Docker-образов с помощью Ansible

[![hexlet-check](https://github.com/AleksVedenyev/devops-engineer-from-scratch-project-76/actions/workflows/hexlet-check.yml/badge.svg)](https://github.com/AleksVedenyev/devops-engineer-from-scratch-project-76/actions)

Автоматизация раскатывания контейнеризированного приложения на кластер машин в облаке

Учебный проект Хекслета: https://ru.hexlet.io/programs/devops-engineer-from-scratch
Как это должно работать: https://asciinema.org/a/v4evn7XjCdou7Yh71IG0ljb0W

# Подготовка серверов к деплою (Ansible)

Проект подготавливает два сервера в Yandex Cloud для запуска приложения в Docker: устанавливает `pip`, Python-модуль `docker` и (при необходимости) Docker Engine.

## Что делает плейбук

`playbook.yml` применяется ко всем хостам из инвентаря (`hosts: all`) и запускает роли из Ansible Galaxy:

- `geerlingguy.pip` — устанавливает `pip` и пакеты из переменной `pip_packages` (модуль `docker`);
- `geerlingguy.docker` — проверяет наличие Docker Engine и устанавливает его, если его нет.

Модуль `docker` для Python нужен, чтобы Ansible мог управлять контейнерами на серверах через коллекцию `community.docker`.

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

Файл `inventory/inventory.yml` описывает группу `webservers` и два сервера:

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

## Запуск

### Установка ролей и коллекций

```bash
make requirements
```

Команда выполняет `ansible-galaxy install -r requirements.yml` и устанавливает роли `geerlingguy.pip`, `geerlingguy.docker` и коллекции `community.docker`, `community.general`.

### Проверка доступности серверов

```bash
ansible all -m ping
```

В ответ каждый сервер должен вернуть `pong`.

### Подготовка серверов

```bash
make setup
```

Команда выполняет `ansible-playbook playbook.yml`. При первом запуске задачи будут со статусом `changed`, при повторном — `ok` (плейбук идемпотентен).

```
