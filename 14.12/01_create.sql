-- ============================================================
-- Практическая работа №7. Вариант №7 «Фитнес-клуб»
-- Этап 1. Создание схемы и базовых таблиц (CREATE)
-- ============================================================

-- 1. Создаем изолированную схему под предметную область
CREATE SCHEMA IF NOT EXISTS fitness_club;
SET search_path TO fitness_club, public;

-- 2. Таблица тренеров
CREATE TABLE trainers (
    trainer_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  VARCHAR(120) NOT NULL,
    specialty  VARCHAR(80)  NOT NULL DEFAULT 'Общая физическая подготовка'
);

-- 3. Таблица посетителей клуба
CREATE TABLE members (
    member_id  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  VARCHAR(120) NOT NULL,
    birth_date DATE NOT NULL CHECK (birth_date >= DATE '1930-01-01'),
    trainer_id INT REFERENCES trainers(trainer_id) ON DELETE SET NULL
);

-- 4. Таблица абонементов
--    (со "временным" столбцом paper_card_no — он удаляется на этапе ALTER)
CREATE TABLE subscriptions (
    sub_id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id     INT NOT NULL REFERENCES members(member_id) ON DELETE CASCADE,
    trainer_id    INT REFERENCES trainers(trainer_id) ON DELETE SET NULL,
    start_dt      DATE NOT NULL DEFAULT CURRENT_DATE,
    end_dt        DATE,
    sub_type      VARCHAR(30) NOT NULL DEFAULT 'Базовый',
    price         NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    paper_card_no VARCHAR(20)
);
