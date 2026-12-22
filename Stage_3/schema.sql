-- Проект «Бронирование номеров в отеле». Структура базы данных (PostgreSQL)
-- Обозначения Б1–Б15 — номера бизнес-правил из отчёта по этапу 1.

SET client_encoding = 'UTF8';

-- Нужно для ограничения Б1: позволяет сравнивать room_id через "=" в индексе GiST
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Клиент
CREATE TABLE client (
    client_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name   varchar(50)  NOT NULL,
    first_name  varchar(50)  NOT NULL,
    phone       varchar(20)  NOT NULL UNIQUE,              -- Б7
    passport    varchar(20)  NOT NULL UNIQUE,              -- Б8
    email       varchar(100)
);

-- Сотрудник
CREATE TABLE employee (
    employee_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name   varchar(50) NOT NULL,
    first_name  varchar(50) NOT NULL,
    position    varchar(50) NOT NULL
);

-- Тип номера
CREATE TABLE room_type (
    room_type_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          varchar(50)   NOT NULL UNIQUE,           -- Б14
    price_per_day numeric(10,2) NOT NULL CHECK (price_per_day > 0),  -- Б3
    capacity      integer       NOT NULL CHECK (capacity > 0)
);

-- Номер. Связь «относится к»: тип номера 1:M номер
CREATE TABLE room (
    room_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_number  varchar(10) NOT NULL UNIQUE,              -- Б6
    floor        integer     NOT NULL,
    status       varchar(20) NOT NULL DEFAULT 'Доступен'
                 CHECK (status IN ('Доступен', 'На обслуживании')),  -- Б9
    room_type_id integer     NOT NULL REFERENCES room_type (room_type_id)
);

-- Услуга
CREATE TABLE service (
    service_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       varchar(50)   NOT NULL UNIQUE,              -- Б15
    price      numeric(10,2) NOT NULL CHECK (price >= 0)   -- Б4
);

-- Бронирование. Связи «оформляет», «включает», «обслуживает» (все 1:M)
CREATE TABLE booking (
    booking_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id     integer NOT NULL REFERENCES client (client_id),
    room_id       integer NOT NULL REFERENCES room (room_id),
    employee_id   integer REFERENCES employee (employee_id),  -- пусто до заезда
    check_in      date    NOT NULL,
    check_out     date    NOT NULL,
    status        varchar(20) NOT NULL DEFAULT 'Новая'
                  CHECK (status IN ('Новая', 'Активна', 'Завершена', 'Отменена')),  -- Б9
    price_per_day numeric(10,2) NOT NULL CHECK (price_per_day > 0),  -- Б3, Б12: цена на момент брони

    CONSTRAINT booking_dates_check CHECK (check_out > check_in),     -- Б2

    -- Сотрудник указан только у броней, по которым был заезд
    CONSTRAINT booking_employee_check CHECK (
        (status IN ('Новая', 'Отменена') AND employee_id IS NULL)
        OR (status IN ('Активна', 'Завершена') AND employee_id IS NOT NULL)
    ),

    -- Б1: у одного номера нет двух действующих броней с пересекающимися датами.
    -- День выезда не входит в период, поэтому в этот день может заехать новый гость.
    CONSTRAINT booking_no_overlap EXCLUDE USING gist (
        room_id WITH =,
        daterange(check_in, check_out) WITH &&
    ) WHERE (status IN ('Новая', 'Активна'))
);

-- Услуги в брони. Связь M:N «заказывает» с атрибутами «Количество» и «Цена услуги»
CREATE TABLE booking_service (
    booking_id integer NOT NULL REFERENCES booking (booking_id),
    service_id integer NOT NULL REFERENCES service (service_id),
    quantity   integer       NOT NULL CHECK (quantity > 0),  -- Б5
    price      numeric(10,2) NOT NULL CHECK (price >= 0),    -- Б4, Б12: цена на момент заказа
    PRIMARY KEY (booking_id, service_id)
);

-- Быстрый просмотр броней клиента (требование П5)
CREATE INDEX booking_client_idx ON booking (client_id);

-- Б13: итоговая стоимость не хранится, а вычисляется в запросе (см. queries.sql).
-- Б10, Б11 и копирование цен по Б12 по отчёту этапа 1 выполняет приложение.
