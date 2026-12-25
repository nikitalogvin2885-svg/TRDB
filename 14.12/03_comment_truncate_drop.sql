-- ============================================================
-- Практическая работа №7. Вариант №7 «Фитнес-клуб»
-- Этап 3. Документирование, очистка и удаление
-- (COMMENT, TRUNCATE, DROP)
-- ============================================================

-- 1. Комментарии к таблицам и ключевым полям
COMMENT ON TABLE  fitness_club.members        IS 'Зарегистрированные посетители фитнес-клуба';
COMMENT ON COLUMN fitness_club.members.phone  IS 'Контактный телефон клиента, уникальный';
COMMENT ON TABLE  fitness_club.subscriptions  IS 'Абонементы посетителей клуба';
COMMENT ON COLUMN fitness_club.subscriptions.expires_at IS 'Дата окончания действия абонемента';

-- 2. Создание временной таблицы журнала импорта
CREATE TABLE temp_import_log (
    log_id      SERIAL PRIMARY KEY,
    imported_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    message     TEXT
);

-- 3. Вставляем 3 тестовые строки
INSERT INTO temp_import_log (message) VALUES
    ('Импорт списка клиентов из CSV: 120 строк'),
    ('Пропущена 1 строка: некорректный телефон'),
    ('Импорт завершён успешно');

-- 4. Быстрая очистка таблицы со сбросом счётчика идентификаторов
TRUNCATE TABLE temp_import_log RESTART IDENTITY CASCADE;

-- 5. Безопасное удаление временной таблицы
DROP TABLE IF EXISTS temp_import_log;
