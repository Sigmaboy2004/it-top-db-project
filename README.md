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
