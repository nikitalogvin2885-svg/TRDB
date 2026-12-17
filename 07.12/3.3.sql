-- 3.3. ТЕСТИРОВАНИЕ МЕХАНИЗМОВ ЦЕЛОСТНОСТИ

-- Подготовка тестовых данных: рейс на 2 места, 2 пассажира
INSERT INTO flights (flight_no, depart_at, capacity)
VALUES ('SU-1001', '2026-12-20 08:30+03', 2);

INSERT INTO passengers (passport_no, full_name)
VALUES ('7524 112233', 'Иванов Иван Иванович'),
       ('7524 445566', 'Петрова Анна Сергеевна');

-- ТЕСТ 1 (Валидный INSERT): первое место продаётся свободно
INSERT INTO tickets (flight_id, seat_no, passenger_id, baggage_kg)
VALUES (1, 1, 1, 23.50);
-- Ожидаемый результат: успешно, строка добавлена.

-- ТЕСТ 2 (Нарушение процедурной целостности): рейс рассчитан на 2 места,
-- продаём третье — счётчик превысит вместимость
INSERT INTO tickets (flight_id, seat_no, passenger_id, baggage_kg)
VALUES (1, 3, 2, 12.00);
-- Ожидаемый результат:
-- ERROR: Продажа билета невозможна: на рейс ID=1 продано 2 мест из 2.
-- Транзакция откатывается.

-- ТЕСТ 3 (Валидный UPDATE): правка веса багажа в существующем билете
UPDATE tickets SET baggage_kg = 25.00
WHERE flight_id = 1 AND seat_no = 1;
-- Ожидаемый результат: успешно.

-- ТЕСТ 4 (Нарушение доменной целостности): отрицательный вес багажа
INSERT INTO tickets (flight_id, seat_no, passenger_id, baggage_kg)
VALUES (1, 2, 2, -5.00);
-- Ожидаемый результат: ERROR: new row for relation "tickets" violates
-- check constraint "tickets_baggage_kg_check". Триггер на вместимость
-- при этом даже не вызывается: CHECK проверяется раньше.

-- ТЕСТ 5 (Нарушение сущностной целостности): повторная продажа места 1
INSERT INTO tickets (flight_id, seat_no, passenger_id, baggage_kg)
VALUES (1, 1, 2, 10.00);
-- Ожидаемый результат: ERROR: duplicate key value violates unique
-- constraint "tickets_pkey" (составной PK flight_id + seat_no).

-- ТЕСТ 6 (Нарушение ссылочной целостности): DELETE рейса с билетами
DELETE FROM flights WHERE flight_id = 1;
-- Ожидаемый результат: ERROR: update or delete on table "flights"
-- violates foreign key constraint on table "tickets" (ON DELETE RESTRICT).

-- ТЕСТ 7 (Валидный DELETE): удаление пассажира без билетов
INSERT INTO passengers (passport_no, full_name)
VALUES ('7524 778899', 'Сидоров Пётр Николаевич');
DELETE FROM passengers WHERE passport_no = '7524 778899';