CREATE SCHEMA practice_oh_no_meow;

CREATE TABLE practice_oh_no_meow.customers (
    customer_id integer PRIMARY KEY,
    name text NOT NULL,
    city text NOT NULL,
    email text
);

CREATE TABLE practice_oh_no_meow.products (
    product_id integer PRIMARY KEY,
    title text NOT NULL,
    category text NOT NULL,
    list_price numeric(10,2) NOT NULL CHECK (list_price >= 0)
);

CREATE TABLE practice_oh_no_meow.orders (
    order_id integer PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES practice_oh_no_meow.customers(customer_id),
    order_date date NOT NULL,
    status text NOT NULL CHECK (status IN ('paid', 'new', 'cancelled'))
);

CREATE TABLE practice_oh_no_meow.order_items (
    order_id integer REFERENCES practice_oh_no_meow.orders(order_id),
    product_id integer REFERENCES practice_oh_no_meow.products(product_id),
    quantity integer NOT NULL CHECK (quantity > 0),
    sale_price numeric(10,2) NOT NULL CHECK (sale_price >= 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO practice_oh_no_meow.customers VALUES
(1, 'Ирина', 'Санкт-Петербург', 'irina@example.test'),
(2, 'Павел', 'Москва', NULL),
(3, 'Ольга', 'Санкт-Петербург', 'olga@example.test'),
(4, 'Антон', 'Казань', NULL),
(5, 'Мария', 'Москва', 'maria@example.test');

INSERT INTO practice_oh_no_meow.products VALUES
(101, 'Ноутбук', 'Компьютеры', 50000),
(102, 'Мышь', 'Аксессуары', 1500),
(103, 'Клавиатура', 'Аксессуары', 3000),
(104, 'Монитор', 'Компьютеры', 15000),
(105, 'Кабель', 'Аксессуары', 500);

INSERT INTO practice_oh_no_meow.orders VALUES
(1001, 1, '2026-12-01', 'paid'),
(1002, 2, '2026-12-02', 'paid'),
(1003, 1, '2026-12-03', 'paid'),
(1004, 3, '2026-12-04', 'new'),
(1005, 4, '2026-12-05', 'cancelled'),
(1006, 2, '2026-12-06', 'paid');

INSERT INTO practice_oh_no_meow.order_items VALUES
(1001, 101, 1, 48000), (1001, 102, 2, 1400),
(1002, 103, 1, 2900), (1003, 102, 1, 1500),
(1003, 104, 1, 14500), (1004, 103, 2, 3000),
(1005, 101, 1, 50000), (1006, 102, 3, 1300),
(1006, 103, 1, 2800);

--1

--1.1
SELECT product_id, title, list_price
FROM practice_oh_no_meow.products
WHERE category = 'Аксессуары' 
  AND list_price BETWEEN 1000 AND 3000
ORDER BY list_price, product_id;

--1.2
SELECT customer_id, name, city
FROM practice_oh_no_meow.customers
WHERE city IN ('Москва', 'Санкт-Петербург')
  AND name ILIKE '%а%'
ORDER BY customer_id;

--1.3
SELECT customer_id, name, COALESCE(email, 'Не указан') AS email_display
FROM practice_oh_no_meow.customers
WHERE email IS NULL
ORDER BY customer_id;

--1.4
SELECT product_id, title,
       CASE 
           WHEN list_price >= 15000 THEN 'Дорогой'
           WHEN list_price >= 3000 THEN 'Средний'
           ELSE 'Бюджетный'
       END AS price_group
FROM practice_oh_no_meow.products
ORDER BY product_id;

--1.5
SELECT product_id, title, list_price
FROM practice_oh_no_meow.products
ORDER BY list_price DESC, product_id ASC
LIMIT 2 OFFSET 2;

--2

--2.1
SELECT COUNT(*) AS order_count,
       COUNT(DISTINCT customer_id) AS customer_count,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM practice_oh_no_meow.orders;

--2.2
SELECT o.order_id, 
       SUM(oi.quantity * oi.sale_price) AS revenue
FROM practice_oh_no_meow.orders o
JOIN practice_oh_no_meow.order_items oi ON o.order_id = oi.order_id
WHERE o.status = 'paid'
GROUP BY o.order_id
ORDER BY o.order_id;

--2.3
SELECT c.customer_id, 
       c.name, 
       COUNT(o.order_id) AS paid_count
FROM practice_oh_no_meow.customers c
JOIN practice_oh_no_meow.orders o ON c.customer_id = o.customer_id
WHERE o.status = 'paid'
GROUP BY c.customer_id, c.name
HAVING COUNT(o.order_id) >= 2
ORDER BY c.customer_id;

--2.4
SELECT p.product_id, 
       p.title,
       COALESCE(SUM(CASE WHEN o.status = 'paid' THEN oi.quantity ELSE 0 END), 0) AS units_sold,
       COALESCE(SUM(CASE WHEN o.status = 'paid' THEN oi.quantity * oi.sale_price ELSE 0 END), 0) AS revenue
FROM practice_oh_no_meow.products p
LEFT JOIN practice_oh_no_meow.order_items oi ON p.product_id = oi.product_id
LEFT JOIN practice_oh_no_meow.orders o ON oi.order_id = o.order_id
GROUP BY p.product_id, p.title
ORDER BY p.product_id;

--3

--3.1
CREATE ROLE oh_no_meow_analyst NOLOGIN;
CREATE ROLE oh_no_meow_manager NOLOGIN;

REVOKE ALL ON SCHEMA practice_oh_no_meow FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA practice_oh_no_meow FROM PUBLIC;

GRANT USAGE ON SCHEMA practice_oh_no_meow TO oh_no_meow_analyst, oh_no_meow_manager;

GRANT SELECT ON ALL TABLES IN SCHEMA practice_oh_no_meow TO oh_no_meow_analyst;

GRANT SELECT ON ALL TABLES IN SCHEMA practice_oh_no_meow TO oh_no_meow_manager;
GRANT INSERT, UPDATE ON practice_oh_no_meow.orders, practice_oh_no_meow.order_items TO oh_no_meow_manager;

--3.2
BEGIN;
SET LOCAL ROLE oh_no_meow_analyst;
SELECT * FROM practice_oh_no_meow.orders;
ROLLBACK;

BEGIN;
SET LOCAL ROLE oh_no_meow_analyst;
UPDATE practice_oh_no_meow.orders SET status = 'paid' WHERE order_id = 1001;
ROLLBACK;

BEGIN;
SET LOCAL ROLE oh_no_meow_manager;
UPDATE practice_oh_no_meow.orders SET status = 'paid' WHERE order_id = 1001;
ROLLBACK;

BEGIN;
SET LOCAL ROLE oh_no_meow_manager;
UPDATE practice_oh_no_meow.products SET list_price = 50000 WHERE product_id = 101;
ROLLBACK;

SELECT 'oh_no_meow_analyst' AS role,
       has_table_privilege('oh_no_meow_analyst', 'practice_oh_no_meow.orders', 'SELECT') AS sel,
       has_table_privilege('oh_no_meow_analyst', 'practice_oh_no_meow.orders', 'INSERT') AS ins,
       has_table_privilege('oh_no_meow_analyst', 'practice_oh_no_meow.orders', 'UPDATE') AS upd,
       has_table_privilege('oh_no_meow_analyst', 'practice_oh_no_meow.orders', 'DELETE') AS del;

SELECT 'oh_no_meow_manager (orders)',
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'SELECT'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'INSERT'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'UPDATE'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'DELETE');

SELECT 'oh_no_meow_manager (products)',
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.products', 'SELECT'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.products', 'INSERT'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.products', 'UPDATE'),
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.products', 'DELETE');

--3.3
REVOKE UPDATE ON practice_oh_no_meow.orders FROM oh_no_meow_manager;

SELECT has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'SELECT') AS can_read,
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'INSERT') AS can_insert,
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'UPDATE') AS can_update,
       has_table_privilege('oh_no_meow_manager', 'practice_oh_no_meow.orders', 'DELETE') AS can_delete;

⠀⠀⠀                                                                                                                                                                
-- /ᐠ_ ꞈ _マ                                                                                                                  ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀