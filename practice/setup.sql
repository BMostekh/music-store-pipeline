-- Practice tables for the P1 exercises. A tiny online shop: 6 customers, 6 orders, 8 order lines.
-- Build a throwaway database (from the repository root):
--   duckdb practice/practice.duckdb < practice/setup.sql
-- Then open it to write your queries:
--   duckdb practice/practice.duckdb

CREATE OR REPLACE TABLE customers (
    customer_id INTEGER,   -- one row per customer
    name        VARCHAR,
    country     VARCHAR
);
INSERT INTO customers VALUES
    (1, 'Ana',   'Bosnia'),
    (2, 'Boris', 'Serbia'),
    (3, 'Cara',  'Bosnia'),
    (4, 'Dino',  'Croatia'),
    (5, 'Eva',   'Bosnia'),
    (6, 'Filip', 'Serbia');

CREATE OR REPLACE TABLE orders (
    order_id    INTEGER,       -- one row per order
    customer_id INTEGER,       -- who placed it
    order_date  DATE,
    total       DECIMAL(10, 2) -- the whole order's value
);
INSERT INTO orders VALUES
    (101, 1, '2024-11-05', 120.00),
    (102, 2, '2024-12-10',  45.50),
    (103, 3, '2025-01-15',  60.00),
    (104, 3, '2025-02-20',  60.00),
    (105, 4, '2025-02-28',  85.24),
    (106, 1, '2025-03-12', 100.00);

CREATE OR REPLACE TABLE order_items (
    order_id INTEGER,          -- which order this line belongs to
    line_no  INTEGER,          -- one row per line of an order
    product  VARCHAR,
    amount   DECIMAL(10, 2)    -- this line's value; the lines of an order add up to orders.total
);
INSERT INTO order_items VALUES
    (101, 1, 'Headphones', 120.00),
    (102, 1, 'Book',        45.50),
    (103, 1, 'Lamp',        35.00),
    (103, 2, 'Mug',         25.00),
    (104, 1, 'Backpack',    60.00),
    (105, 1, 'Shoes',       85.24),
    (106, 1, 'Jacket',      70.00),
    (106, 2, 'Scarf',       30.00);
