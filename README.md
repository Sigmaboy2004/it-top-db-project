# IT TOP · Бронирование компьютеров

Администратор клуба использует внутренний интерфейс, чтобы найти клиента и закрепить за ним свободные ПК на выбранное время.

## Сценарий и правила

1. Администратор находит клиента по телефону или добавляет карточку.
2. Выбирает время, зал и свободные места. Время брони не короче 30 минут. Интервалы полуоткрытые: бронь до 16:00 не конфликтует с началом другой в 16:00.
3. Сервис создаёт заголовок брони и по одной позиции на ПК. Активные позиции одного ПК не могут перекрываться; отменённая позиция больше не блокирует место.
4. При приходе отмечается время и регистрируется игровая сессия; по окончании фиксируется время завершения. Бронь допускает несколько ПК; сессия незапланированного гостя возможна без брони.

**Вопрос для отчёта:** сколько позиций и плановых часов приходится на каждый зал в выбранном периоде и сколько позиций отменено? Период берётся как [начало, конец).

**Нормализация:** название зала и его вместимость хранятся в rooms, характеристики ПК — в hardware_profiles. В компьютере остаются два внешних ключа: так переименование зала или изменение профиля не требует править каждую строку инвентаря.

1:N — зал и его ПК; M:N — брони и ПК через позиции. PK — первичный ключ, FK — внешний, UK — уникальный.

### `rooms`: справочник залов

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `room_id` | INTEGER NOT NULL | PK |
| `room_code` | VARCHAR(30) NOT NULL | UK |
| `room_name` | VARCHAR(100) NOT NULL | – |
| `room_type` | VARCHAR(30) NOT NULL | – |
| `capacity` | INTEGER NOT NULL | – |
| `description` | TEXT NULL | – |

Связь: `computers.room_id → rooms.room_id`.

Ограничения: Вместимость положительная.

### `hardware_profiles`: справочник сборок ПК

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `profile_id` | INTEGER NOT NULL | PK |
| `profile_name` | VARCHAR(100) NOT NULL | UK |
| `headphones` | VARCHAR(100) NULL | – |
| `monitor_model` | VARCHAR(150) NULL | – |
| `monitor_diagonal` | NUMERIC(4,1) NULL | – |
| `monitor_resolution` | VARCHAR(30) NULL | – |
| `monitor_refresh_rate` | INTEGER NULL | – |
| `keyboard` | VARCHAR(100) NULL | – |
| `mouse` | VARCHAR(100) NULL | – |
| `processor` | VARCHAR(150) NULL | – |
| `graphics_card` | VARCHAR(150) NULL | – |
| `ram_gb` | INTEGER NULL | – |
| `ram_type` | VARCHAR(20) NULL | – |
| `description` | TEXT NULL | – |

Связь: `computers.profile_id → hardware_profiles.profile_id`.

Ограничения: Заданные объём RAM и частота монитора положительные.

### `computers`: инвентарные места

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `computer_id` | INTEGER NOT NULL | PK |
| `computer_code` | VARCHAR(30) NOT NULL | UK |
| `room_id` | INTEGER NOT NULL | FK |
| `profile_id` | INTEGER NOT NULL | FK |
| `computer_status` | VARCHAR(20) NOT NULL | – |
| `description` | TEXT NULL | – |

Связь: `booking_items.computer_id → computers.computer_id; gaming_sessions.computer_id → computers.computer_id`.

Ограничения: Состояние: available, occupied или maintenance.

### `clients`: карточки клиентов

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `client_id` | INTEGER NOT NULL | PK |
| `first_name` | VARCHAR(100) NOT NULL | – |
| `last_name` | VARCHAR(100) NULL | – |
| `phone` | VARCHAR(20) NOT NULL | UK |
| `email` | VARCHAR(150) NULL | – |
| `registered_at` | TIMESTAMPTZ NOT NULL | – |
| `notes` | TEXT NULL | – |

Связь: `bookings.client_id и gaming_sessions.client_id → clients.client_id`.

### `employees`: сотрудники, оформляющие брони

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `employee_id` | INTEGER NOT NULL | PK |
| `first_name` | VARCHAR(100) NOT NULL | – |
| `last_name` | VARCHAR(100) NULL | – |
| `login` | VARCHAR(50) NOT NULL | UK |
| `role` | VARCHAR(30) NOT NULL | – |
| `is_active` | BOOLEAN NOT NULL | – |
| `created_at` | TIMESTAMPTZ NOT NULL | – |

Связь: `bookings.employee_id → employees.employee_id`.

Ограничения: Роль admin или manager.

### `bookings`: заголовки броней

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `booking_id` | INTEGER NOT NULL | PK |
| `client_id` | INTEGER NOT NULL | FK |
| `employee_id` | INTEGER NOT NULL | FK |
| `created_at` | TIMESTAMPTZ NOT NULL | – |
| `booking_status` | VARCHAR(30) NOT NULL | – |
| `notes` | TEXT NULL | – |

Связь: `booking_items.booking_id → bookings.booking_id`.

Ограничения: active, completed, cancelled или partially_cancelled.

### `booking_items`: связующая таблица бронь–ПК

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `booking_item_id` | INTEGER NOT NULL | PK |
| `booking_id` | INTEGER NOT NULL | FK |
| `computer_id` | INTEGER NOT NULL | FK |
| `start_at` | TIMESTAMPTZ NOT NULL | – |
| `end_at` | TIMESTAMPTZ NOT NULL | – |
| `item_status` | VARCHAR(20) NOT NULL | – |
| `arrived_at` | TIMESTAMPTZ NULL | – |
| `cancelled_at` | TIMESTAMPTZ NULL | – |
| `cancellation_reason` | TEXT NULL | – |

Связь: `gaming_sessions.booking_item_id → booking_items.booking_item_id (не более одной сессии на позицию)`.

Ограничения: Минимум 30 минут; запрет пересечений для reserved/arrived по одному ПК.

### `gaming_sessions`: фактические игровые сессии

| Поле | Тип и правила NULL | Ключ |
|---|---|---|
| `session_id` | INTEGER NOT NULL | PK |
| `computer_id` | INTEGER NOT NULL | FK |
| `client_id` | INTEGER NULL | FK |
| `booking_item_id` | INTEGER NULL | FK, UK |
| `started_at` | TIMESTAMPTZ NOT NULL | – |
| `ended_at` | TIMESTAMPTZ NULL | – |
| `session_status` | VARCHAR(20) NOT NULL | – |

Ограничения: Статус active/completed; если завершение задано, оно позже начала.

## Развёртывание (PostgreSQL 15)

На пустой учебной базе: `psql -v ON_ERROR_STOP=1 -d <db> -f schema.sql`, затем так же запустить `seed.sql`. Скрипты запускаются в указанном порядке; повторно на заполненной базе их не запускают.

Справочники rooms и hardware_profiles заполнены целиком: шесть залов и три комплектации. Для проверки есть NULL в почте клиента, компьютеры без броней, события точно на обеих границах ноября, а у трёх сотрудников разное количество броней.

| Таблица | Фактически строк |
|---|---:|
| `rooms` | 6 |
| `hardware_profiles` | 3 |
| `computers` | 48 |
| `clients` | 24 |
| `employees` | 20 |
| `bookings` | 24 |
| `booking_items` | 25 |
| `gaming_sessions` | 22 |

Отдельные проверки, не являющиеся частью seed.sql: несуществующий зал отклонён внешним ключом `computers_room_id_fkey` (23503); повтор кода PC-C-01 отклонён `computers_computer_code_key` (23505). Тестовые вставки не изменили таблицы.

## ER-диаграмма фактической схемы

```mermaid
erDiagram
    rooms {
        integer room_id PK "INTEGER NOT NULL"
        varchar room_code UK "VARCHAR(30) NOT NULL"
        varchar room_name "VARCHAR(100) NOT NULL"
        varchar room_type "VARCHAR(30) NOT NULL"
        integer capacity "INTEGER NOT NULL"
        text description "TEXT NULL"
    }
    hardware_profiles {
        integer profile_id PK "INTEGER NOT NULL"
        varchar profile_name UK "VARCHAR(100) NOT NULL"
        varchar headphones "VARCHAR(100) NULL"
        varchar monitor_model "VARCHAR(150) NULL"
        numeric monitor_diagonal "NUMERIC(4,1) NULL"
        varchar monitor_resolution "VARCHAR(30) NULL"
        integer monitor_refresh_rate "INTEGER NULL"
        varchar keyboard "VARCHAR(100) NULL"
        varchar mouse "VARCHAR(100) NULL"
        varchar processor "VARCHAR(150) NULL"
        varchar graphics_card "VARCHAR(150) NULL"
        integer ram_gb "INTEGER NULL"
        varchar ram_type "VARCHAR(20) NULL"
        text description "TEXT NULL"
    }
    computers {
        integer computer_id PK "INTEGER NOT NULL"
        varchar computer_code UK "VARCHAR(30) NOT NULL"
        integer room_id FK "INTEGER NOT NULL"
        integer profile_id FK "INTEGER NOT NULL"
        varchar computer_status "VARCHAR(20) NOT NULL"
        text description "TEXT NULL"
    }
    clients {
        integer client_id PK "INTEGER NOT NULL"
        varchar first_name "VARCHAR(100) NOT NULL"
        varchar last_name "VARCHAR(100) NULL"
        varchar phone UK "VARCHAR(20) NOT NULL"
        varchar email "VARCHAR(150) NULL"
        timestamptz registered_at "TIMESTAMPTZ NOT NULL"
        text notes "TEXT NULL"
    }
    employees {
        integer employee_id PK "INTEGER NOT NULL"
        varchar first_name "VARCHAR(100) NOT NULL"
        varchar last_name "VARCHAR(100) NULL"
        varchar login UK "VARCHAR(50) NOT NULL"
        varchar role "VARCHAR(30) NOT NULL"
        boolean is_active "BOOLEAN NOT NULL"
        timestamptz created_at "TIMESTAMPTZ NOT NULL"
    }
    bookings {
        integer booking_id PK "INTEGER NOT NULL"
        integer client_id FK "INTEGER NOT NULL"
        integer employee_id FK "INTEGER NOT NULL"
        timestamptz created_at "TIMESTAMPTZ NOT NULL"
        varchar booking_status "VARCHAR(30) NOT NULL"
        text notes "TEXT NULL"
    }
    booking_items {
        integer booking_item_id PK "INTEGER NOT NULL"
        integer booking_id FK "INTEGER NOT NULL"
        integer computer_id FK "INTEGER NOT NULL"
        timestamptz start_at "TIMESTAMPTZ NOT NULL"
        timestamptz end_at "TIMESTAMPTZ NOT NULL"
        varchar item_status "VARCHAR(20) NOT NULL"
        timestamptz arrived_at "TIMESTAMPTZ NULL"
        timestamptz cancelled_at "TIMESTAMPTZ NULL"
        text cancellation_reason "TEXT NULL"
    }
    gaming_sessions {
        integer session_id PK "INTEGER NOT NULL"
        integer computer_id FK "INTEGER NOT NULL"
        integer client_id FK "INTEGER NULL"
        integer booking_item_id FK, UK "INTEGER NULL"
        timestamptz started_at "TIMESTAMPTZ NOT NULL"
        timestamptz ended_at "TIMESTAMPTZ NULL"
        varchar session_status "VARCHAR(20) NOT NULL"
    }
    rooms ||..o{ computers : "room_id"
    hardware_profiles ||..o{ computers : "profile_id"
    clients ||..o{ bookings : "client_id"
    employees ||..o{ bookings : "employee_id"
    bookings ||..o{ booking_items : "booking_id"
    computers ||..o{ booking_items : "computer_id"
    computers ||..o{ gaming_sessions : "computer_id"
    clients o|..o{ gaming_sessions : "client_id"
    booking_items o|..o| gaming_sessions : "booking_item_id"
```
