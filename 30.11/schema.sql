DROP SCHEMA IF EXISTS hotel CASCADE;
CREATE SCHEMA hotel;
SET search_path TO hotel, public;

-- 1. Пользовательский тип-перечисление: категории номеров
CREATE TYPE room_category AS ENUM (
    'standard',
    'comfort',
    'business',
    'suite',
    'deluxe'
);

-- 2. Пользовательские домены

CREATE DOMAIN discount_percent AS NUMERIC(5,2)
    CHECK (VALUE >= 0 AND VALUE <= 100);

CREATE DOMAIN ru_phone AS VARCHAR(12)
    CHECK (VALUE ~ '^\+7\d{10}$');

-- 3. Явная последовательность для сквозной нумерации броней
CREATE SEQUENCE seq_booking_number START WITH 10000 INCREMENT BY 1;
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- 4. Гости
CREATE TABLE guests (
    guest_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   VARCHAR(120) NOT NULL,
    phone       ru_phone     NOT NULL,
    email       VARCHAR(120) NOT NULL UNIQUE,
    passport_no VARCHAR(11)  NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 5. Типы номеров: категория, цена за сутки, удобства (JSONB)
CREATE TABLE room_types (
    type_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category   room_category NOT NULL,
    base_price NUMERIC(10,2) NOT NULL CHECK (base_price > 0),
    capacity   SMALLINT      NOT NULL CHECK (capacity BETWEEN 1 AND 8),
    amenities  JSONB NOT NULL DEFAULT '{}'::jsonb
);

-- 6. Физические номера отеля
CREATE TABLE rooms (
    room_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id    SMALLINT    NOT NULL,             -- корпус/здание
    room_number VARCHAR(6)  NOT NULL,
    type_id     INT         NOT NULL REFERENCES room_types(type_id) ON DELETE RESTRICT,
    floor       SMALLINT    NOT NULL CHECK (floor BETWEEN -2 AND 40),
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    -- Номер уникален в рамках корпуса, а не всей базы
    UNIQUE (hotel_id, room_number)
);

-- 7. Бронирования: DATERANGE + защита от пересечений
CREATE TABLE bookings (
    booking_id     BIGINT PRIMARY KEY DEFAULT nextval('seq_booking_number'),
    room_id        INT NOT NULL REFERENCES rooms(room_id)  ON DELETE CASCADE,
    guest_id       INT NOT NULL REFERENCES guests(guest_id) ON DELETE RESTRICT,

    stay           DATERANGE NOT NULL
                   CHECK (LOWER(stay) < UPPER(stay)),

    discount       discount_percent NOT NULL DEFAULT 0,

    nights         SMALLINT GENERATED ALWAYS AS (UPPER(stay) - LOWER(stay)) STORED,

    extra_services JSONB     NOT NULL DEFAULT '{}'::jsonb,

    status         VARCHAR(15) NOT NULL DEFAULT 'confirmed'
                   CHECK (status IN ('confirmed', 'checked_in',
                                     'checked_out', 'canceled')),

    total_price    NUMERIC(12,2),

    created_at     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT bookings_no_overlap
        EXCLUDE USING gist (
            room_id WITH =,
            stay   WITH &&
        ) WHERE (status <> 'canceled')
);

-- 8. Триггер расчёта итоговой стоимости total_price = ночей * цена за сутки * (1 - скидка/100)
CREATE OR REPLACE FUNCTION hotel.calc_booking_price()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_price NUMERIC(10,2);
BEGIN
    SELECT t.base_price INTO v_price
    FROM hotel.rooms r
    JOIN hotel.room_types t ON t.type_id = r.type_id
    WHERE r.room_id = NEW.room_id;

    IF v_price IS NULL THEN
        RAISE EXCEPTION 'Номер % не найден', NEW.room_id;
    END IF;

    NEW.total_price := ROUND(
        (UPPER(NEW.stay) - LOWER(NEW.stay)) * v_price * (1 - NEW.discount / 100),
        2
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_booking_price
    BEFORE INSERT OR UPDATE OF room_id, stay, discount ON hotel.bookings
    FOR EACH ROW
    EXECUTE FUNCTION hotel.calc_booking_price();

-- 9. Индексы для сложных структур данных

-- GIN-индексы: ускоряют поиск по JSONB (удобства, доп. услуги)
CREATE INDEX idx_room_types_amenities_gin ON hotel.room_types USING GIN (amenities);
CREATE INDEX idx_bookings_services_gin    ON hotel.bookings   USING GIN (extra_services);

-- GiST-индекс: ускоряет поиск свободных номеров в заданный период
CREATE INDEX idx_bookings_stay_gist ON hotel.bookings USING GIST (stay);

-- B-tree: типовые выборки по брони и статусу
CREATE INDEX idx_bookings_guest  ON hotel.bookings (guest_id);
CREATE INDEX idx_bookings_status ON hotel.bookings (status) WHERE status <> 'canceled';

-- 10. Тестовые данные
INSERT INTO hotel.guests (full_name, phone, email, passport_no) VALUES
    ('Иванов Пётр Сергеевич',    '+79031234567', 'ivanov@example.com',    '4509 123456'),
    ('Смирнова Анна Викторовна', '+79169876543', 'smirnova@example.com',  '7702 654321'),
    ('Карпов Олег Дмитриевич',   '+79514445566', 'karpov@example.com',    '5204 111222');

INSERT INTO hotel.room_types (category, base_price, capacity, amenities) VALUES
    ('standard', 3500.00, 2,
     '{"wifi": true, "tv": true, "sea_view": false, "minibar": false}'),
    ('comfort',  5200.00, 2,
     '{"wifi": true, "tv": true, "sea_view": true,  "minibar": false}'),
    ('business', 8900.00, 2,
     '{"wifi": true, "tv": true, "sea_view": true,  "minibar": true,  "workdesk": true}'),
    ('suite',   14500.00, 4,
     '{"wifi": true, "tv": true, "sea_view": true,  "minibar": true,  "jacuzzi": true}');

INSERT INTO hotel.rooms (hotel_id, room_number, type_id, floor) VALUES
    (1, '101', 1, 1),
    (1, '102', 1, 1),
    (1, '201', 2, 2),
    (1, '301', 3, 3),
    (1, '401', 4, 4),
    (2, '101', 2, 1);

INSERT INTO hotel.bookings (room_id, guest_id, stay, discount, extra_services) VALUES
    (1, 1, daterange('2026-07-01', '2026-07-10'), 10,
     '{"breakfast": true, "transfer": true}'),
    (3, 2, daterange('2026-07-01', '2026-07-05'), 0,
     '{"breakfast": true}'),
    (5, 3, daterange('2026-07-12', '2026-07-20'), 15,
     '{"spa": true, "late_checkout": true}');

-- 11. Демонстрация работы структур данных
-- 11.1. Сгенерированные столбцы и триггер: nights и total_price посчитаны сами
SELECT booking_id, stay, nights, discount, total_price
FROM hotel.bookings
ORDER BY booking_id;

-- 11.2. JSONB: номера с видом на море (оператор @> — «содержит»)
SELECT r.hotel_id, r.room_number, t.category, t.base_price
FROM hotel.rooms r
JOIN hotel.room_types t ON t.type_id = r.type_id
WHERE t.amenities @> '{"sea_view": true}';

-- 11.3. JSONB: брони с трансфером
SELECT booking_id, extra_services
FROM hotel.bookings
WHERE extra_services @> '{"transfer": true}';

-- 11.4. DATERANGE: свободен ли номер 1 в первой декаде июля? Свободен, если нет пересекающихся активных броней
SELECT NOT EXISTS (
    SELECT 1 FROM hotel.bookings
    WHERE room_id = 1
      AND status <> 'canceled'
      AND stay && daterange('2026-07-01', '2026-07-10')
) AS room_1_is_free;

-- 12. Проверка защит (каждый блок выполняйте отдельно — ошибки ожидаемы)

-- 12.1. Нарушение домена: скидка 150% > 100
-- ERROR: value for domain discount_percent violates check constraint
-- INSERT INTO hotel.bookings (room_id, guest_id, stay, discount)
-- VALUES (2, 1, daterange('2026-08-01', '2026-08-05'), 150);

-- 12.2. Нарушение исключающего ограничения: пересечение броней номера 1
-- (уже занят 1–10 июля; здесь пытаемся занять 5–12)
-- ERROR: conflicting key value violates exclusion constraint "bookings_no_overlap"
-- INSERT INTO hotel.bookings (room_id, guest_id, stay, discount)
-- VALUES (1, 2, daterange('2026-07-05', '2026-07-12'), 0);

-- 12.3. Соседство без пересечения — валидно: выезд 10-го и заезд 10-го стыкуются корректно, верхняя граница диапазона не включается
INSERT INTO hotel.bookings (room_id, guest_id, stay, discount)
VALUES (1, 2, daterange('2026-07-10', '2026-07-14'), 0);
