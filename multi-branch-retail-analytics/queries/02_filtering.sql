-- =====================================================
-- 02_insert_data.sql
-- Кейс 25: TechMarket — тестовые данные
-- Колонки полностью совпадают с 01_create_tables.sql
-- Запускать после 01_create_tables.sql, до 03_constraints.sql
-- =====================================================

TRUNCATE
    product_tags, tags, return_items, returns, payments, deliveries,
    reviews, order_items, orders, customer_addresses, customers,
    discounts, employee_shifts, expenses, stock_movements,
    purchase_order_items, purchase_orders, warehouse_stock, warehouses,
    products, categories, brands, suppliers, employees, departments,
    branches, cities
RESTART IDENTITY CASCADE;

-- ---------- 1. СПРАВОЧНИКИ ----------

INSERT INTO cities (city_name, region) VALUES
('Алматы', 'Алматы қаласы'),
('Астана', 'Астана қаласы'),
('Шымкент', 'Шымкент қаласы'),
('Қарағанды', 'Қарағанды облысы'),
('Ақтөбе', 'Ақтөбе облысы'),
('Атырау', 'Атырау облысы'),
('Өскемен', 'Шығыс Қазақстан облысы'),
('Павлодар', 'Павлодар облысы'),
('Тараз', 'Жамбыл облысы'),
('Қостанай', 'Қостанай облысы'),
('Орал', 'Батыс Қазақстан облысы'),
('Ақтау', 'Маңғыстау облысы'),
('Семей', 'Шығыс Қазақстан облысы'),
('Қызылорда', 'Қызылорда облысы'),
('Петропавл', 'Солтүстік Қазақстан облысы');

INSERT INTO departments (department_name) VALUES
('Продажи'),
('Склад и логистика'),
('Маркетинг'),
('Финансы'),
('IT-поддержка'),
('Клиентский сервис'),
('Закупки'),
('Доставка'),
('Администрация'),
('Бухгалтерия');

INSERT INTO brands (brand_name, country) VALUES
('Samsung', 'Южная Корея'),
('Apple', 'США'),
('Xiaomi', 'Китай'),
('Sony', 'Япония'),
('Lenovo', 'Китай'),
('Asus', 'Тайвань'),
('Huawei', 'Китай'),
('LG', 'Южная Корея'),
('Philips', 'Нидерланды'),
('Bosch', 'Германия'),
('HP', 'США'),
('JBL', 'США');

-- Корневые категории: id 1–4
INSERT INTO categories (category_name, parent_category_id) VALUES
('Электроника', NULL),
('Бытовая техника', NULL),
('Компьютеры', NULL),
('Аксессуары', NULL);

-- Дочерние категории: id 5–10
INSERT INTO categories (category_name, parent_category_id) VALUES
('Смартфоны', 1),
('Ноутбуки', 3),
('Телевизоры', 1),
('Крупная бытовая техника', 2),
('Мелкая бытовая техника', 2),
('Наушники и колонки', 4);

INSERT INTO tags (tag_name) VALUES
('Хит продаж'), ('Новинка'), ('Скидка'), ('Премиум'),
('Бюджетный'), ('Подарок'), ('Эко'), ('Гарантия 2 года'),
('Беспроводной'), ('Игровой'), ('Компактный'), ('Для дома');

INSERT INTO discounts (discount_name, discount_percent, start_date, end_date, is_active)
SELECT 'Акция #' || n,
       5 + (n * 3) % 26,
       DATE '2025-01-01' + n * 30,
       DATE '2025-01-01' + n * 30 + 20,
       n % 3 <> 0
FROM generate_series(1, 12) AS g(n);

INSERT INTO suppliers (supplier_name, city_id, contact_email, phone, rating, is_active)
SELECT 'ТОО Поставщик ' || n,
       ((n - 1) % 15) + 1,
       'supplier' || n || '@supply.kz',
       '+7727' || lpad(n::text, 6, '0'),
       3 + (n % 4) * 0.5,
       n <> 7
FROM generate_series(1, 12) AS g(n);

-- ---------- 2. ФИЛИАЛЫ, СОТРУДНИКИ, СКЛАДЫ ----------

-- Филиал n находится в городе n (city_id 1–12)
INSERT INTO branches (branch_name, city_id, address, phone, opened_date, is_active)
SELECT 'ТехМаркет ' || c.city_name,
       c.city_id,
       'пр. Центральный, ' || (c.city_id * 10),
       '+7727' || lpad((c.city_id * 111)::text, 6, '0'),
       DATE '2018-01-01' + c.city_id * 100,
       TRUE
FROM cities c
WHERE c.city_id <= 12;

INSERT INTO employees (full_name, email, phone, branch_id, department_id, position, salary, hire_date, is_active)
SELECT (ARRAY['Асель','Данияр','Айгерим','Ерлан','Мадина','Нурлан','Самал','Бауыржан','Жанар','Алмас'])[(n % 10) + 1]
       || ' ' ||
       (ARRAY['Сарсенов','Нуртаев','Касымова','Омаров','Алиев','Токтарова','Серикбаев','Ермекова','Жумабеков','Мусина'])[((n * 3) % 10) + 1],
       'emp' || n || '@techmarket.kz',
       '+7701' || lpad(n::text, 7, '0'),
       ((n - 1) % 12) + 1,
       ((n - 1) % 6) + 1,
       (ARRAY['Продавец-консультант','Кассир','Менеджер смены','Кладовщик','Курьер','Аналитик'])[(n % 6) + 1],
       150000 + (n % 10) * 10000,
       DATE '2019-01-01' + n * 20,
       n <> 13
FROM generate_series(1, 60) AS g(n);

-- Склад при каждом филиале (warehouse_id = branch_id)
INSERT INTO warehouses (warehouse_name, branch_id, city_id, address, capacity)
SELECT 'Склад филиала ' || b.branch_id,
       b.branch_id,
       b.city_id,
       'ул. Складская, ' || b.branch_id,
       5000 + b.branch_id * 500
FROM branches b;

INSERT INTO employee_shifts (employee_id, branch_id, shift_date, start_time, end_time, hours_worked)
SELECT e.employee_id,
       e.branch_id,
       DATE '2026-01-01' + g.n * 2,
       CASE WHEN g.n % 2 = 0 THEN TIME '09:00' ELSE TIME '14:00' END,
       CASE WHEN g.n % 2 = 0 THEN TIME '17:00' ELSE TIME '22:00' END,
       8
FROM generate_series(1, 150) AS g(n)
JOIN employees e ON e.employee_id = ((g.n - 1) % 60) + 1;

INSERT INTO expenses (branch_id, department_id, expense_category, amount, expense_date, description)
SELECT ((n - 1) % 12) + 1,
       ((n - 1) % 6) + 1,
       (ARRAY['Аренда','Коммунальные услуги','Зарплата','Реклама','Логистика','Ремонт'])[(n % 6) + 1],
       50000 + n * 1000,
       DATE '2025-01-01' + n * 6,
       'Расход №' || n
FROM generate_series(1, 120) AS g(n);

-- ---------- 3. ТОВАРЫ И СКЛАД ----------

INSERT INTO products (sku, product_name, brand_id, category_id, supplier_id, price, cost_price, created_at, is_active)
SELECT 'TM-' || lpad(s.p::text, 4, '0'),
       (ARRAY['Смартфон','Ноутбук','Телевизор','Наушники','Стиральная машина','Чайник','Пылесос','Планшет','Монитор','Колонка'])[((s.p - 1) % 10) + 1]
       || ' ' || (ARRAY['Pro','Lite','Max','Mini','Air'])[((s.p - 1) % 5) + 1]
       || ' ' || s.p,
       ((s.p - 1) % 12) + 1,
       (ARRAY[5,6,7,10,8,9,9,5,3,10])[((s.p - 1) % 10) + 1],
       ((s.p - 1) % 12) + 1,
       s.price,
       ROUND(s.price * 0.7, 2),
       TIMESTAMP '2025-01-01',
       TRUE
FROM (
    SELECT p, 10000 + ((p * 7919) % 300) * 1000 AS price
    FROM generate_series(1, 30) AS g(p)
) s;

INSERT INTO product_tags (product_id, tag_id)
SELECT g.p, v.t
FROM generate_series(1, 30) AS g(p)
CROSS JOIN LATERAL (VALUES (((g.p - 1) % 12) + 1), (((g.p + 4) % 12) + 1)) AS v(t);

INSERT INTO warehouse_stock (warehouse_id, product_id, quantity, min_stock_level, updated_at)
SELECT w.warehouse_id,
       p.product_id,
       (w.warehouse_id * p.product_id * 7) % 60,
       5,
       TIMESTAMP '2026-11-01'
FROM warehouses w
CROSS JOIN products p;

INSERT INTO stock_movements (product_id, from_warehouse_id, to_warehouse_id, movement_type, quantity, movement_date, note)
SELECT pid,
       CASE WHEN m = 0 THEN NULL ELSE wh END,
       CASE WHEN m = 1 THEN NULL ELSE (wh % 12) + 1 END,
       CASE m WHEN 0 THEN 'IN' WHEN 1 THEN 'OUT' ELSE 'TRANSFER' END,
       1 + n % 20,
       TIMESTAMP '2025-06-01' + n * INTERVAL '1 day',
       'Движение #' || n
FROM (
    SELECT n,
           ((n * 7) % 30) + 1 AS pid,
           ((n - 1) % 12) + 1 AS wh,
           n % 3 AS m
    FROM generate_series(1, 150) AS g(n)
) s;

-- ---------- 4. ЗАКУПКИ ----------

INSERT INTO purchase_orders (supplier_id, warehouse_id, employee_id, order_date, status, total_cost)
SELECT ((n - 1) % 12) + 1,
       ((n - 1) % 12) + 1,
       ((n - 1) % 60) + 1,
       DATE '2025-01-01' + n * 9,
       CASE n % 3 WHEN 0 THEN 'RECEIVED' WHEN 1 THEN 'PENDING' ELSE 'CANCELLED' END,
       0
FROM generate_series(1, 40) AS g(n);

INSERT INTO purchase_order_items (purchase_order_id, product_id, quantity, unit_cost)
SELECT ((g.n - 1) % 40) + 1,
       p.product_id,
       10 + g.n % 20,
       p.cost_price
FROM generate_series(1, 80) AS g(n)
JOIN products p ON p.product_id = ((g.n - 1) * 7) % 30 + 1;

UPDATE purchase_orders po
SET total_cost = COALESCE((
    SELECT SUM(i.quantity * i.unit_cost)
    FROM purchase_order_items i
    WHERE i.purchase_order_id = po.purchase_order_id
), 0);

-- ---------- 5. КЛИЕНТЫ ----------

INSERT INTO customers (full_name, email, phone, registered_at)
SELECT (ARRAY['Асель','Данияр','Айгерим','Ерлан','Мадина','Нурлан','Самал','Бауыржан','Жанар','Алмас'])[(c % 10) + 1]
       || ' ' ||
       (ARRAY['Сарсенов','Нуртаев','Касымова','Омаров','Алиев','Токтарова','Серикбаев','Ермекова','Жумабеков','Мусина'])[((c * 3) % 10) + 1],
       'customer' || c || '@mail.kz',
       '+7702' || lpad(c::text, 7, '0'),
       TIMESTAMP '2024-01-01' + c * INTERVAL '1 day'
FROM generate_series(1, 250) AS g(c);

-- Один адрес на клиента: address_id совпадает с customer_id
INSERT INTO customer_addresses (customer_id, city_id, street, postal_code, is_default)
SELECT c, ((c - 1) % 15) + 1, 'ул. Абая, д. ' || c, '050000', TRUE
FROM generate_series(1, 250) AS g(c);

-- ---------- 6. ПРОДАЖИ ----------

INSERT INTO orders (customer_id, branch_id, employee_id, address_id, discount_id, order_date, status, total_amount)
SELECT ((o - 1) % 250) + 1,
       ((o - 1) % 12) + 1,
       ((o - 1) % 12) + 1 + 12 * (((o - 1) / 12) % 5),
       ((o - 1) % 250) + 1,
       CASE WHEN o % 4 = 0 THEN ((o - 1) % 12) + 1 END,
       TIMESTAMP '2025-01-01' + ((o * 37) % 660) * INTERVAL '1 day' + (o % 12) * INTERVAL '1 hour',
       CASE
           WHEN o % 10 = 0 THEN 'CANCELLED'
           WHEN o % 10 = 1 THEN 'NEW'
           WHEN o % 10 IN (2, 3) THEN 'PAID'
           WHEN o % 10 IN (4, 5) THEN 'SHIPPED'
           ELSE 'DELIVERED'
       END,
       0
FROM generate_series(1, 600) AS g(o);

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id,
       p.product_id,
       1 + (o.order_id + g.n) % 3,
       p.price
FROM orders o
CROSS JOIN generate_series(1, 2) AS g(n)
JOIN products p ON p.product_id = ((o.order_id * 7 + (g.n - 1) * 13) % 30) + 1;

-- Итог заказа с учётом скидки
UPDATE orders o
SET total_amount = ROUND(
    (SELECT SUM(i.quantity * i.unit_price) FROM order_items i WHERE i.order_id = o.order_id)
    * (1 - COALESCE((SELECT d.discount_percent FROM discounts d WHERE d.discount_id = o.discount_id), 0) / 100),
    2);

-- ---------- 7. ПЛАТЕЖИ, ДОСТАВКА, ОТЗЫВЫ ----------

INSERT INTO payments (order_id, amount, payment_method, payment_status, paid_at)
SELECT o.order_id,
       o.total_amount,
       CASE o.order_id % 4 WHEN 0 THEN 'CASH' WHEN 1 THEN 'CARD' WHEN 2 THEN 'KASPI' ELSE 'TRANSFER' END,
       CASE
           WHEN o.order_id % 25 = 0 THEN 'FAILED'
           WHEN o.status = 'CANCELLED' THEN 'REFUNDED'
           WHEN o.status = 'NEW' THEN 'PENDING'
           ELSE 'COMPLETED'
       END,
       CASE WHEN o.status = 'NEW' OR o.order_id % 25 = 0 THEN NULL ELSE o.order_date END
FROM orders o;

INSERT INTO deliveries (order_id, warehouse_id, delivery_cost, shipped_at, delivered_at, status)
SELECT o.order_id,
       o.branch_id,
       1500 + (o.order_id % 5) * 500,
       o.order_date + INTERVAL '1 day',
       CASE WHEN o.status = 'DELIVERED' THEN o.order_date + INTERVAL '3 days' END,
       CASE WHEN o.status = 'DELIVERED' THEN 'DELIVERED' ELSE 'IN_TRANSIT' END
FROM orders o
WHERE o.status IN ('SHIPPED', 'DELIVERED');

-- Один отзыв на клиента: пары (customer_id, product_id) уникальны
INSERT INTO reviews (customer_id, product_id, rating, comment, created_at)
SELECT r,
       ((r * 11) % 30) + 1,
       (r % 5) + 1,
       'Отзыв клиента №' || r,
       TIMESTAMP '2025-02-01' + r * INTERVAL '1 day'
FROM generate_series(1, 200) AS g(r);

-- ---------- 8. ВОЗВРАТЫ ----------

-- Заказы с id = 10n-3 имеют статус DELIVERED (у них o.id % 10 = 7)
INSERT INTO returns (order_id, customer_id, branch_id, return_date, reason, status)
SELECT o.order_id,
       o.customer_id,
       o.branch_id,
       o.order_date + INTERVAL '5 days',
       'Причина возврата №' || g.n,
       CASE g.n % 3 WHEN 0 THEN 'REQUESTED' WHEN 1 THEN 'APPROVED' ELSE 'REFUNDED' END
FROM generate_series(1, 40) AS g(n)
JOIN orders o ON o.order_id = 10 * g.n - 3;

INSERT INTO return_items (return_id, product_id, quantity, refund_amount)
SELECT r.return_id,
       p.product_id,
       1,
       p.price
FROM returns r
JOIN products p ON p.product_id = ((r.order_id * 7) % 30) + 1;

-- ---------- 9. ПРОВЕРКА ОБЪЁМА ----------

SELECT 'cities' AS table_name, COUNT(*) AS rows_count FROM cities
UNION ALL SELECT 'branches', COUNT(*) FROM branches
UNION ALL SELECT 'employees', COUNT(*) FROM employees
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'product_tags', COUNT(*) FROM product_tags
UNION ALL SELECT 'warehouse_stock', COUNT(*) FROM warehouse_stock
UNION ALL SELECT 'stock_movements', COUNT(*) FROM stock_movements
UNION ALL SELECT 'purchase_order_items', COUNT(*) FROM purchase_order_items
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'deliveries', COUNT(*) FROM deliveries
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews
UNION ALL SELECT 'returns', COUNT(*) FROM returns
UNION ALL SELECT 'return_items', COUNT(*) FROM return_items
UNION ALL SELECT 'employee_shifts', COUNT(*) FROM employee_shifts
UNION ALL SELECT 'expenses', COUNT(*) FROM expenses;