BEGIN;
CREATE SCHEMA club;
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;
SET LOCAL search_path=club,public;

CREATE TABLE rooms (
    room_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_code VARCHAR(30) NOT NULL UNIQUE,
    room_name VARCHAR(100) NOT NULL,
    room_type VARCHAR(30) NOT NULL,
    capacity INTEGER NOT NULL CHECK (capacity > 0),
    description TEXT
);

CREATE TABLE hardware_profiles (
    profile_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_name VARCHAR(100) NOT NULL UNIQUE,
    headphones VARCHAR(100),
    monitor_model VARCHAR(150),
    monitor_diagonal NUMERIC(4,1),
    monitor_resolution VARCHAR(30),
    monitor_refresh_rate INTEGER CHECK (monitor_refresh_rate IS NULL OR monitor_refresh_rate > 0),
    keyboard VARCHAR(100),
    mouse VARCHAR(100),
    processor VARCHAR(150),
    graphics_card VARCHAR(150),
    ram_gb INTEGER CHECK (ram_gb IS NULL OR ram_gb > 0),
    ram_type VARCHAR(20),
    description TEXT
);

CREATE TABLE computers (
    computer_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_code VARCHAR(30) NOT NULL UNIQUE,
    room_id INTEGER NOT NULL REFERENCES rooms(room_id),
    profile_id INTEGER NOT NULL REFERENCES hardware_profiles(profile_id),
    computer_status VARCHAR(20) NOT NULL DEFAULT 'available'
        CHECK (computer_status IN ('available', 'occupied', 'maintenance')),
    description TEXT
);

CREATE TABLE clients (
    client_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100),
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(150),
    registered_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);

CREATE TABLE employees (
    employee_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100),
    login VARCHAR(50) NOT NULL UNIQUE,
    role VARCHAR(30) NOT NULL DEFAULT 'admin' CHECK (role IN ('admin', 'manager')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE bookings (
    booking_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id INTEGER NOT NULL REFERENCES clients(client_id),
    employee_id INTEGER NOT NULL REFERENCES employees(employee_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    booking_status VARCHAR(30) NOT NULL DEFAULT 'active'
        CHECK (booking_status IN ('active', 'completed', 'cancelled', 'partially_cancelled')),
    notes TEXT
);

CREATE TABLE booking_items (
    booking_item_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id INTEGER NOT NULL REFERENCES bookings(booking_id),
    computer_id INTEGER NOT NULL REFERENCES computers(computer_id),
    start_at TIMESTAMPTZ NOT NULL,
    end_at TIMESTAMPTZ NOT NULL,
    item_status VARCHAR(20) NOT NULL DEFAULT 'reserved'
        CHECK (item_status IN ('reserved', 'arrived', 'cancelled', 'no_show', 'completed')),
    arrived_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    cancellation_reason TEXT,
    
    CHECK (end_at > start_at),
    CHECK (end_at >= start_at + INTERVAL '30 minutes'),
    
    -- ЗАЩИТА ОТ ДВОЙНОГО БРОНИРОВАНИЯ ОДНОГО ПК НА ОДНО ВРЕМЯ
    EXCLUDE USING gist (
        computer_id WITH =,
        tstzrange(start_at, end_at, '[)') WITH &&
    )
    WHERE (item_status IN ('reserved', 'arrived'))
);

CREATE TABLE gaming_sessions (
    session_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_id INTEGER NOT NULL REFERENCES computers(computer_id),
    client_id INTEGER REFERENCES clients(client_id),
    booking_item_id INTEGER UNIQUE REFERENCES booking_items(booking_item_id),
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMPTZ,
    session_status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (session_status IN ('active', 'completed')),
    CHECK (ended_at IS NULL OR ended_at > started_at)
);
COMMIT;
