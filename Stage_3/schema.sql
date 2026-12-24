SET client_encoding = 'UTF8';

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TABLE client (
    client_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name   varchar(50)  NOT NULL,
    first_name  varchar(50)  NOT NULL,
    phone       varchar(20)  NOT NULL UNIQUE,
    passport    varchar(20)  NOT NULL UNIQUE,
    email       varchar(100)
);

CREATE TABLE employee (
    employee_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name   varchar(50) NOT NULL,
    first_name  varchar(50) NOT NULL,
    position    varchar(50) NOT NULL
);

CREATE TABLE room_type (
    room_type_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          varchar(50)   NOT NULL UNIQUE,
    price_per_day numeric(10,2) NOT NULL CHECK (price_per_day > 0),
    capacity      integer       NOT NULL CHECK (capacity > 0)
);

CREATE TABLE room (
    room_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_number  varchar(10) NOT NULL UNIQUE,
    floor        integer     NOT NULL,
    status       varchar(20) NOT NULL DEFAULT 'Доступен'
                 CHECK (status IN ('Доступен', 'На обслуживании')),
    room_type_id integer     NOT NULL REFERENCES room_type (room_type_id)
);

CREATE TABLE service (
    service_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       varchar(50)   NOT NULL UNIQUE,
    price      numeric(10,2) NOT NULL CHECK (price >= 0)
);

CREATE TABLE booking (
    booking_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id     integer NOT NULL REFERENCES client (client_id),
    room_id       integer NOT NULL REFERENCES room (room_id),
    employee_id   integer REFERENCES employee (employee_id),
    check_in      date    NOT NULL,
    check_out     date    NOT NULL,
    status        varchar(20) NOT NULL DEFAULT 'Новая'
                  CHECK (status IN ('Новая', 'Активна', 'Завершена', 'Отменена')),
    price_per_day numeric(10,2) NOT NULL CHECK (price_per_day > 0),

    CONSTRAINT booking_dates_check CHECK (check_out > check_in),

    CONSTRAINT booking_employee_check CHECK (
        (status IN ('Новая', 'Отменена') AND employee_id IS NULL)
        OR (status IN ('Активна', 'Завершена') AND employee_id IS NOT NULL)
    ),

    CONSTRAINT booking_no_overlap EXCLUDE USING gist (
        room_id WITH =,
        daterange(check_in, check_out) WITH &&
    ) WHERE (status IN ('Новая', 'Активна'))
);

CREATE TABLE booking_service (
    booking_id integer NOT NULL REFERENCES booking (booking_id),
    service_id integer NOT NULL REFERENCES service (service_id),
    quantity   integer       NOT NULL CHECK (quantity > 0),
    price      numeric(10,2) NOT NULL CHECK (price >= 0),
    PRIMARY KEY (booking_id, service_id)
);

CREATE INDEX booking_client_idx ON booking (client_id);
