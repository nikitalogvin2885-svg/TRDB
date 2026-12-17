-- 3.2. ПРОЦЕДУРНАЯ ЦЕЛОСТНОСТЬ (триггер контроля вместимости)
-- Обычный CHECK не может обращаться к другим строкам таблицы tickets
-- и к полю capacity другой таблицы (flights), поэтому контроль
-- «число проданных мест < вместимости борта» реализуется триггером.

CREATE OR REPLACE FUNCTION fn_check_flight_capacity()
RETURNS TRIGGER AS $$
DECLARE
    v_capacity INT;
    v_sold INT;
BEGIN
    -- Блокируем строку рейса от параллельных изменений (защита от гонки)
    SELECT capacity INTO v_capacity
    FROM flights
    WHERE flight_id = NEW.flight_id
    FOR UPDATE;

    -- Считаем уже проданные места на рейс
    SELECT COUNT(*) INTO v_sold
    FROM tickets
    WHERE flight_id = NEW.flight_id;

    IF v_sold >= v_capacity THEN
        RAISE EXCEPTION 'Продажа билета невозможна: на рейс ID=% продано % мест из %',
            NEW.flight_id, v_sold, v_capacity;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Привязка триггера: срабатывает при вставке и при изменении рейса/места в билете
CREATE TRIGGER trg_check_capacity
BEFORE INSERT OR UPDATE OF flight_id ON tickets
FOR EACH ROW
EXECUTE FUNCTION fn_check_flight_capacity();