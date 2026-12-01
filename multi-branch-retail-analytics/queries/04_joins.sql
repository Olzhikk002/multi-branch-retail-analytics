-- =====================================================
-- 04_joins.sql
-- Модуль 4: INNER, LEFT, RIGHT, FULL OUTER JOIN, UNION
-- =====================================================

-- ---------- INNER JOIN ----------

-- 1. INNER JOIN (2 таблицы): заказы с именами клиентов
SELECT o.order_id,
       c.full_name AS клиент,
       o.order_date,
       o.total_amount
FROM orders o
INNER JOIN customers c ON c.customer_id = o.customer_id
WHERE o.status <> 'CANCELLED'
ORDER BY o.order_date DESC
LIMIT 20;

-- 2. INNER JOIN (3 таблицы): выручка по категориям
--    order_items -> products -> categories
SELECT cat.category_name,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       SUM(oi.quantity)                 AS units_sold
FROM order_items oi
INNER JOIN products p   ON p.product_id = oi.product_id
INNER JOIN categories cat ON cat.category_id = p.category_id
INNER JOIN orders o     ON o.order_id = oi.order_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY cat.category_name
ORDER BY revenue DESC;

-- 3. INNER JOIN (4 таблицы): заказы с городом филиала
--    orders -> customers, orders -> branches -> cities
SELECT o.order_id,
       c.full_name     AS клиент,
       b.branch_name   AS филиал,
       ci.city_name    AS город,
       o.total_amount
FROM orders o
INNER JOIN customers c ON c.customer_id = o.customer_id
INNER JOIN branches  b ON b.branch_id   = o.branch_id
INNER JOIN cities    ci ON ci.city_id   = b.city_id
ORDER BY o.total_amount DESC
LIMIT 20;

-- 4. INNER JOIN (3 таблицы): товары с тегами
--    products -> product_tags -> tags (связь M:M)
SELECT p.product_name,
       t.tag_name
FROM products p
INNER JOIN product_tags pt ON pt.product_id = p.product_id
INNER JOIN tags t          ON t.tag_id      = pt.tag_id
ORDER BY p.product_name, t.tag_name
LIMIT 30;

-- 5. INNER JOIN: возвраты с товарами и причиной
SELECT r.return_id,
       p.product_name,
       ri.quantity,
       ri.refund_amount,
       r.status
FROM returns r
INNER JOIN return_items ri ON ri.return_id = r.return_id
INNER JOIN products p      ON p.product_id = ri.product_id
ORDER BY ri.refund_amount DESC;

-- ---------- LEFT JOIN ----------

-- 6. LEFT JOIN: все клиенты, включая тех, у кого нет заказов
--    Условие по заказам стоит в ON, а не в WHERE, иначе LEFT JOIN превратится в INNER
SELECT c.customer_id,
       c.full_name,
       COUNT(o.order_id) AS orders_count
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
                  AND o.status <> 'CANCELLED'
GROUP BY c.customer_id, c.full_name
ORDER BY orders_count ASC, c.customer_id
LIMIT 20;

-- 7. LEFT JOIN: товары без тегов покажут NULL в tag_name
--    (3 таблицы: products -> product_tags -> tags)
SELECT p.product_id,
       p.product_name,
       t.tag_name
FROM products p
LEFT JOIN product_tags pt ON pt.product_id = p.product_id
LEFT JOIN tags t          ON t.tag_id      = pt.tag_id
ORDER BY p.product_id, t.tag_name;

-- 8. LEFT JOIN: сотрудники и их смены, включая сотрудников без смен
SELECT e.full_name,
       e.position,
       COUNT(s.shift_id) AS shifts_count
FROM employees e
LEFT JOIN employee_shifts s ON s.employee_id = e.employee_id
GROUP BY e.employee_id, e.full_name, e.position
ORDER BY shifts_count ASC
LIMIT 20;

-- ---------- RIGHT JOIN ----------

-- 9. RIGHT JOIN: все товары, включая те, на которые нет отзывов
--    Результат тот же, что LEFT JOIN с другим порядком таблиц, но показываем логику RIGHT
SELECT r.review_id,
       p.product_id,
       p.product_name,
       r.rating
FROM reviews r
RIGHT JOIN products p ON p.product_id = r.product_id
ORDER BY p.product_id;

-- 10. RIGHT JOIN: все филиалы и их заказы, включая филиалы без заказов
SELECT o.order_id,
       b.branch_name,
       o.total_amount
FROM orders o
RIGHT JOIN branches b ON b.branch_id = o.branch_id
ORDER BY b.branch_name, o.order_id;

-- ---------- FULL OUTER JOIN ----------

-- 11. FULL OUTER JOIN: филиалы и склады.
--     Покажет филиалы без склада и склады без филиала (если такие есть)
SELECT b.branch_id,
       b.branch_name,
       w.warehouse_id,
       w.warehouse_name
FROM branches b
FULL OUTER JOIN warehouses w ON w.branch_id = b.branch_id
ORDER BY b.branch_id NULLS LAST, w.warehouse_id;

-- 12. FULL OUTER JOIN: категории и товары
--     Категории без товаров и товары без категории (их быть не должно, NOT NULL)
SELECT c.category_id,
       c.category_name,
       p.product_id,
       p.product_name
FROM categories c
FULL OUTER JOIN products p ON p.category_id = c.category_id
ORDER BY c.category_id NULLS LAST, p.product_id;

-- ---------- SELF JOIN ----------

-- 13. Самосоединение: подкатегории и их родительские категории
SELECT child.category_name  AS подкатегория,
       parent.category_name AS родительская_категория
FROM categories child
INNER JOIN categories parent ON parent.category_id = child.parent_category_id
ORDER BY parent.category_name, child.category_name;

-- ---------- UNION ----------

-- 14. UNION: все люди в системе (клиенты и сотрудники) в одном списке
--     UNION убирает дубликаты
SELECT full_name, 'Клиент' AS роль, email
FROM customers
UNION
SELECT full_name, 'Сотрудник' AS роль, email
FROM employees
ORDER BY роль, full_name
LIMIT 30;

-- 15. UNION ALL: все города, где есть филиалы или клиенты (с дубликатами)
SELECT ci.city_name, 'Филиал' AS тип
FROM branches b
JOIN cities ci ON ci.city_id = b.city_id
UNION ALL
SELECT ci.city_name, 'Адрес клиента' AS тип
FROM customer_addresses a
JOIN cities ci ON ci.city_id = a.city_id
ORDER BY city_name, тип
LIMIT 30;