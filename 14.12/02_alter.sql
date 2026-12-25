-- ============================================================
-- Практическая работа №7. Вариант №7 «Фитнес-клуб»
-- Этап 2. Модификация структуры таблиц (ALTER TABLE)
-- ВАЖНО: блоки выполняются строго по порядку!
-- ============================================================

-- 1. Добавляем новый столбец телефона с уникальным ограничением
ALTER TABLE members
    ADD COLUMN phone VARCHAR(20) UNIQUE;

-- 2. Меняем размерность столбца ФИО тренера: 120 -> 150 символов
ALTER TABLE trainers
    ALTER COLUMN full_name TYPE VARCHAR(150);

-- 3. Переименовываем столбец end_dt в expires_at
--    (делаем это ДО добавления CHECK, чтобы ограничение
--     ссылалось на уже существующий столбец)
ALTER TABLE subscriptions
    RENAME COLUMN end_dt TO expires_at;

-- 4. Добавляем именованное ограничение целостности:
--    окончание действия абонемента должно быть позже начала
ALTER TABLE subscriptions
    ADD CONSTRAINT chk_subscription_dates CHECK (expires_at > start_dt);

-- 5. Удаляем устаревший столбец бумажной карты
ALTER TABLE subscriptions
    DROP COLUMN paper_card_no;
