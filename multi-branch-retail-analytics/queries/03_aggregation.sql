-- =====================================================
-- 03_aggregation.sql
-- Модули 2 и 3: COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING
-- =====================================================

-- 1. Общие показатели по заказам (без групп)
--    Отменённые заказы исключаем, чтобы не искажать выручку
SELECT COUNT(*)           AS orders_count,
       SUM(total_amount)  AS total_revenue,
       AVG(total_amount)  AS avg_check,
       MIN(total_amount)  AS min_check,
       MAX(total_amount)  AS max_check
FROM orders
WHERE status <> 'CANCELLED';

-- 2. Выручка по филиалам: GROUP BY + HAVING + WHERE
--    HAVING оставляет только филиалы с достаточным количеством заказов
SELECT b.branch_name,
       COUNT(o.order_id)    AS orders_count,
       SUM(o.total_amount)  AS revenue,
       AVG(o.total_amount)  AS avg_check
FROM orders o
JOIN branches b ON b.branch_id = o.branch_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY b.branch_name
HAVING COUNT(o.order_id) >= 30
ORDER BY revenue DESC;

-- 3. Динамика продаж по месяцам: GROUP BY по дате
SELECT DATE_TRUNC('month', order_date) AS month,
       COUNT(*)                        AS orders_count,
       SUM(total_amount)               AS revenue
FROM orders
WHERE status <> 'CANCELLED'
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month;

-- 4. Категории товаров: средняя цена, фильтр по активным товарам
--    HAVING отсекает категории со средней ценой ниже 150 000 ₸
SELECT c.category_name,
       COUNT(p.product_id)  AS products_count,
       AVG(p.price)         AS avg_price,
       MIN(p.price)         AS min_price,
       MAX(p.price)         AS max_price
FROM products p
JOIN categories c ON c.category_id = p.category_id
WHERE p.is_active = TRUE
GROUP BY c.category_name
HAVING AVG(p.price) > 150000
ORDER BY avg_price DESC;

-- 5. Сотрудники по отделам: зарплаты только у активных сотрудников
--    HAVING оставляет отделы, где работают минимум 5 человек
SELECT d.department_name,
       COUNT(e.employee_id) AS staff_count,
       AVG(e.salary)        AS avg_salary,
       MIN(e.salary)        AS min_salary,
       MAX(e.salary)        AS max_salary
FROM employees e
JOIN departments d ON d.department_id = e.department_id
WHERE e.is_active = TRUE
GROUP BY d.department_name
HAVING COUNT(e.employee_id) >= 5
ORDER BY avg_salary DESC;

-- 6. Рейтинг товаров по отзывам: только отзывы за 2025 год
--    HAVING оставляет товары с хорошей средней оценкой и минимум 3 отзывами
SELECT p.product_name,
       COUNT(r.review_id)   AS reviews_count,
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM reviews r
JOIN products p ON p.product_id = r.product_id
WHERE r.created_at >= '2025-01-01'
  AND r.created_at <  '2026-01-01'
GROUP BY p.product_name
HAVING COUNT(r.review_id) >= 3
   AND AVG(r.rating) >= 3
ORDER BY avg_rating DESC, reviews_count DESC;

-- 7. Клиенты по городам: только адреса по умолчанию
--    HAVING оставляет города, где набралось минимум 10 клиентов
SELECT c.city_name,
       COUNT(a.customer_id) AS customers_count
FROM customer_addresses a
JOIN cities c ON c.city_id = a.city_id
WHERE a.is_default = TRUE
GROUP BY c.city_name
HAVING COUNT(a.customer_id) >= 10
ORDER BY customers_count DESC;

-- 8. Способы оплаты: только успешные платежи
SELECT payment_method,
       COUNT(*)        AS payments_count,
       SUM(amount)     AS total_amount,
       AVG(amount)     AS avg_amount
FROM payments
WHERE payment_status = 'COMPLETED'
GROUP BY payment_method
ORDER BY total_amount DESC;

-- 9. Расходы по категориям за 2025 год
--    HAVING оставляет категории, где сумма расходов превышает порог
SELECT expense_category,
       COUNT(*)      AS expenses_count,
       SUM(amount)   AS total_spent
FROM expenses
WHERE expense_date >= '2025-01-01'
  AND expense_date <  '2026-01-01'
GROUP BY expense_category
HAVING SUM(amount) > 1000000
ORDER BY total_spent DESC;

-- 10. Зарплаты по должностям: MIN, MAX, AVG
SELECT position,
       COUNT(*)       AS employees_count,
       MIN(salary)    AS min_salary,
       MAX(salary)    AS max_salary,
       AVG(salary)    AS avg_salary
FROM employees
GROUP BY position
ORDER BY avg_salary DESC;