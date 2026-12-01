-- =====================================================
-- 01_basic_queries.sql
-- Модуль 1: базовые SELECT, DISTINCT, ORDER BY, LIMIT
-- =====================================================

-- 1. Все города (простой SELECT всех столбцов)
SELECT *
FROM cities;

-- 2. Топ-10 самых дорогих товаров
SELECT product_id, product_name, price
FROM products
ORDER BY price DESC
LIMIT 10;

-- 3. Уникальные статусы заказов
SELECT DISTINCT status
FROM orders
ORDER BY status;

-- 4. Способы оплаты, которые использовались клиентами
SELECT DISTINCT payment_method
FROM payments
ORDER BY payment_method;

-- 5. Последние 5 зарегистрированных клиентов (с псевдонимами столбцов)
SELECT full_name AS клиент,
       email     AS почта,
       registered_at AS дата_регистрации
FROM customers
ORDER BY registered_at DESC
LIMIT 5;

-- 6. Филиалы по городам (сортировка по нескольким столбцам)
SELECT branch_name, city_id, address
FROM branches
ORDER BY city_id ASC, branch_name ASC;

-- 7. Уникальные регионы, в которых есть города
SELECT DISTINCT region
FROM cities
ORDER BY region;

-- 8. Пропускаем первые 10 товаров и берём следующие 5 (пагинация)
SELECT product_id, product_name
FROM products
ORDER BY product_id
LIMIT 5 OFFSET 10;