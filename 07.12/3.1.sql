-- 3.1. ДЕКЛАРАТИВНАЯ ЦЕЛОСТНОСТЬ (DDL)

CREATE SCHEMA IF NOT EXISTS airline_integrity;
SET search_path TO airline_integrity, public;

-- 1. Таблица рейсов (сущностная и доменная целостность)
CREATE TABLE flights (
    flight_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    flight_no VARCHAR(10) NOT NULL UNIQUE,
    depart_at TIMESTAMPTZ NOT NULL,
    capacity INT NOT NULL CHECK (capacity > 0)
);

-- 2. Таблица пассажиров
CREATE TABLE passengers (
    passenger_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    passport_no VARCHAR(20) NOT NULL UNIQUE,
    full_name VARCHAR(200) NOT NULL
);

-- 3. Таблица билетов (ссылочная целостность + составной ключ)
CREATE TABLE tickets (
    flight_id INT NOT NULL
        REFERENCES flights(flight_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    seat_no INT NOT NULL CHECK (seat_no > 0),
    passenger_id INT NOT NULL
        REFERENCES passengers(passenger_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    baggage_kg NUMERIC(5, 2) NOT NULL CHECK (baggage_kg >= 0),
    sold_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (flight_id, seat_no)
);