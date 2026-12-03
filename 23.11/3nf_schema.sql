CREATE SCHEMA IF NOT EXISTS fitness_3nf;
SET search_path TO fitness_3nf, public;

-- 1. Справочник клиентов
CREATE TABLE clients (
    client_id  SERIAL PRIMARY KEY,
    full_name  VARCHAR(120) NOT NULL
);

-- 2. Справочник типов абонементов (цена привязана к типу, а не к карте устранение транзитивной зависимости)

CREATE TABLE membership_types (
    type_id   SERIAL PRIMARY KEY,
    type_name VARCHAR(60) NOT NULL UNIQUE,
    price     NUMERIC(10, 2) NOT NULL CHECK (price >= 0)
);

-- 3. Клубные карты (связка клиент <-> тип абонемента)
CREATE TABLE memberships (
    card_id   SERIAL PRIMARY KEY,
    client_id INT NOT NULL REFERENCES clients(client_id)          ON DELETE RESTRICT,
    type_id   INT NOT NULL REFERENCES membership_types(type_id)   ON DELETE RESTRICT,
    UNIQUE (client_id, type_id)
);

-- 4. Справочник тренеров (специализация -- атрибут тренера)
CREATE TABLE trainers (
    trainer_id     SERIAL PRIMARY KEY,
    full_name      VARCHAR(120) NOT NULL,
    specialization VARCHAR(60) NOT NULL
);

-- 5. Справочник залов
CREATE TABLE halls (
    hall_id   SERIAL PRIMARY KEY,
    hall_name VARCHAR(60) NOT NULL UNIQUE
);

-- 6. Расписание тренировок
CREATE TABLE trainings (
    training_id   SERIAL PRIMARY KEY,
    training_name VARCHAR(80) NOT NULL,
    training_date DATE NOT NULL,
    trainer_id    INT NOT NULL REFERENCES trainers(trainer_id) ON DELETE RESTRICT,
    hall_id       INT NOT NULL REFERENCES halls(hall_id)       ON DELETE RESTRICT
);

-- 7. Посещения: разрешение связи M:N "карта <-> тренировка". Ключ состоит из двух внешних ключей => НФБК выполняется автоматически (нет неключевых атрибутов).
CREATE TABLE visits (
    card_id     INT NOT NULL REFERENCES memberships(card_id)      ON DELETE CASCADE,
    training_id INT NOT NULL REFERENCES trainings(training_id)    ON DELETE CASCADE,
    PRIMARY KEY (card_id, training_id)
);
