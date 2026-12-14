SET search_path TO practice_67;

CREATE TABLE raw_orders (
    order_id integer PRIMARY KEY,
    order_date date NOT NULL,
    customer_id integer NOT NULL,
    customer_name text NOT NULL,
    customer_phone text,
    items text NOT NULL
);

INSERT INTO raw_orders VALUES
    (2001, '2026-11-20', 11, 'Анна', '70000000011', '201|Монитор|1|18000;202|Кабель|2|400'),
    (2002, '2026-11-21', 11, 'Анна', '70000000011', '202|Кабель|1|350;203|Наушники|1|2500'),
    (2003, '2026-11-21', 12, 'Борис', NULL, '201|Монитор|2|17500'),
    (2004, '2026-11-22', 13, 'Вера', '70000000013', '203|Наушники|2|2400');

SELECT * FROM raw_orders;

CREATE TABLE order_lines_1nf (
    order_id integer NOT NULL,
    order_date date NOT NULL,
    customer_id integer NOT NULL,
    customer_name text NOT NULL,
    customer_phone text,
    product_id integer NOT NULL,
    product_title text NOT NULL,
    quantity integer NOT NULL,
    sale_unit_price numeric(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT order_lines_1nf_qty_ck CHECK (quantity > 0),
    CONSTRAINT order_lines_1nf_price_ck CHECK (sale_unit_price >= 0)
);


INSERT INTO order_lines_1nf (
    order_id, order_date, customer_id, customer_name, customer_phone,
    product_id, product_title, quantity, sale_unit_price
)
SELECT
    r.order_id,
    r.order_date,
    r.customer_id,
    r.customer_name,
    r.customer_phone,
    split_part(item, '|', 1)::integer AS product_id,
    split_part(item, '|', 2) AS product_title,
    split_part(item, '|', 3)::integer AS quantity,
    split_part(item, '|', 4)::numeric(10, 2) AS sale_unit_price
FROM raw_orders r
CROSS JOIN LATERAL string_to_table(r.items, ';') AS item;

SELECT * FROM order_lines_1nf ORDER BY order_id, product_id;

CREATE TABLE products_2nf (
    product_id integer PRIMARY KEY,
    product_title text NOT NULL
);

INSERT INTO products_2nf (product_id, product_title)
SELECT DISTINCT product_id, product_title
FROM order_lines_1nf;

CREATE TABLE orders_2nf (
    order_id integer PRIMARY KEY,
    order_date date NOT NULL,
    customer_id integer NOT NULL,
    customer_name text NOT NULL,
    customer_phone text NULL
);

INSERT INTO orders_2nf (order_id, order_date, customer_id, customer_name, customer_phone)
SELECT DISTINCT order_id, order_date, customer_id, customer_name, customer_phone
FROM order_lines_1nf;

CREATE TABLE order_items_2nf (
    order_id integer NOT NULL REFERENCES orders_2nf(order_id),
    product_id integer NOT NULL REFERENCES products_2nf(product_id),
    quantity integer NOT NULL,
    sale_unit_price numeric(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT order_items_2nf_qty_ck CHECK (quantity > 0),
    CONSTRAINT order_items_2nf_price_ck CHECK (sale_unit_price >= 0)
);

INSERT INTO order_items_2nf (order_id, product_id, quantity, sale_unit_price)
SELECT order_id, product_id, quantity, sale_unit_price
FROM order_lines_1nf;

SELECT 'products_2nf' AS tbl, COUNT(*) AS rows_count, COUNT(DISTINCT product_id) AS unique_ids FROM products_2nf
UNION ALL
SELECT 'orders_2nf', COUNT(*), COUNT(DISTINCT order_id) FROM orders_2nf
UNION ALL
SELECT 'order_items_2nf', COUNT(*), COUNT(DISTINCT (order_id, product_id)) FROM order_items_2nf;

CREATE TABLE customers_3nf (
    customer_id integer PRIMARY KEY,
    customer_name text NOT NULL,
    customer_phone text NULL
);

INSERT INTO customers_3nf (customer_id, customer_name, customer_phone)
SELECT DISTINCT customer_id, customer_name, customer_phone
FROM orders_2nf;

CREATE TABLE orders_3nf (
    order_id integer PRIMARY KEY,
    order_date date NOT NULL,
    customer_id integer NOT NULL REFERENCES customers_3nf(customer_id)
);

INSERT INTO orders_3nf (order_id, order_date, customer_id)
SELECT order_id, order_date, customer_id
FROM orders_2nf;

CREATE TABLE products_3nf (
    product_id integer PRIMARY KEY,
    product_title text NOT NULL
);

INSERT INTO products_3nf (product_id, product_title)
SELECT product_id, product_title
FROM products_2nf;

CREATE TABLE order_items_3nf (
    order_id integer NOT NULL REFERENCES orders_3nf(order_id),
    product_id integer NOT NULL REFERENCES products_3nf(product_id),
    quantity integer NOT NULL,
    sale_unit_price numeric(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT order_items_3nf_qty_ck CHECK (quantity > 0),
    CONSTRAINT order_items_3nf_price_ck CHECK (sale_unit_price >= 0)
);

INSERT INTO order_items_3nf (order_id, product_id, quantity, sale_unit_price)
SELECT order_id, product_id, quantity, sale_unit_price
FROM order_items_2nf;

SELECT * FROM customers_3nf ORDER BY customer_id;
SELECT * FROM orders_3nf ORDER BY order_id;
SELECT * FROM products_3nf ORDER BY product_id;
SELECT * FROM order_items_3nf ORDER BY order_id, product_id;

SELECT 
    oi.order_id,
    c.customer_name,
    p.product_title,
    oi.quantity,
    (oi.sale_unit_price * 100)::bigint AS price_cents,
    (oi.sale_unit_price * oi.quantity * 100)::bigint AS total_cents
FROM order_items_3nf oi
JOIN orders_3nf o ON oi.order_id = o.order_id
JOIN customers_3nf c ON o.customer_id = c.customer_id
JOIN products_3nf p ON oi.product_id = p.product_id
ORDER BY oi.order_id, oi.product_id;

BEGIN;
INSERT INTO order_items_3nf (order_id, product_id, quantity, sale_unit_price)
VALUES (2001, 201, 1, 18000.00);

ROLLBACK;

BEGIN;
INSERT INTO orders_3nf (order_id, order_date, customer_id)
VALUES (2005, '2026-11-23', 999);

ROLLBACK;

BEGIN;
INSERT INTO order_items_3nf (order_id, product_id, quantity, sale_unit_price)
VALUES (2004, 201, 0, 18000.00);

ROLLBACK;