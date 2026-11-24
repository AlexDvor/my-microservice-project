# Домашнє завдання: Docker

Простий Django-проєкт із PostgreSQL та Nginx. Гілка: `lesson-4`.

## Сервіси

- `web` — Django 5.2 на Python 3.12, порт 8000 усередині Docker-мережі.
- `db` — PostgreSQL 16; дані зберігаються у volume `postgres_data`.
- `nginx` — проксирує запити з `http://localhost` на `http://django:8000`.
  Ім'я `django` — мережевий alias сервісу `web`.

## Локальний запуск

Потрібен Docker із Docker Compose. Запускайте команди з кореня репозиторію.
Значення для навчального запуску вже задані в Compose. За бажанням скопіюйте
`.env.example` у `.env` і змініть їх. `.env` виключений із Git та Docker-образу.

```bash
docker compose up -d --build
```

Якщо встановлена окрема команда Docker Compose, використовуйте:

```bash
docker-compose up -d --build
```

Під час запуску `web` чекає готовності PostgreSQL, застосовує міграції та
запускає Django. Nginx чекає успішного HTTP healthcheck застосунку.

## Ручна перевірка після запуску

1. Відкрийте [http://localhost](http://localhost).
2. Сторінка має показати: «Django працює. Підключення до PostgreSQL успішне.»
   Перед відповіддю виконується запит `SELECT 1` до PostgreSQL.
3. Перевірте стан сервісів і журнал:

```bash
docker compose ps
docker compose logs web db nginx
```

За потреби перевірте з'єднання безпосередньо в PostgreSQL:

```bash
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT 1;"'
```

Зупинка зі збереженням даних:

```bash
docker compose down
```

Це локальне навчальне налаштування: використовується Django `runserver`,
навчальні паролі та DEBUG. HTTP-порт опублікований лише на `127.0.0.1`.

## Публікація для перевірки ментором

Гілку `lesson-4` створено. Після власної перевірки виконайте вручну:

```bash
git add .
git commit -m "Add Dockerized Django project with PostgreSQL and Nginx"
git push -u origin lesson-4
```

Під час підготовки файлів застосунок і контейнери не запускалися;
локальна працездатність ще не перевірена. Коміт і push не виконувалися.

Попередній файл `install_dev_tools.sh` залишений із минулого завдання;
для запуску цього проєкту через Docker він не потрібен.
