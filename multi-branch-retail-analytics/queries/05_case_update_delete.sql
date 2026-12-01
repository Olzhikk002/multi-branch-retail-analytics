-- =====================================================
-- 05_case_update_delete.sql
-- Модуль 5: CASE WHEN
-- Модуль 6: UPDATE, DELETE, ALTER TABLE, DROP TABLE
-- =====================================================

-- ---------- CASE WHEN ----------

-- 1. CASE: сегментация клиентов по количеству заказов
WITH cust_orders AS (
    SELECT customer_id, COUNT(*) AS orders_count
    FROM orders
    WHERE status <> 'CANCELLED'
    GROUP BY customer_id
)
SELECT c.full_name,
       COALESCE(co.orders_count, 0) AS orders_count,
       CASE
           WHEN COALESCE(co.orders_count, 0) >= 4 THEN 'Постоянный'
           WHEN COALESCE(co.orders_count, 0) >= 2 THEN 'Активный'
           WHEN COALESCE(co.orders_count, 0) = 1  THEN 'Новый'
           ELSE 'Пассивный'
       END AS segment
FROM customers c
LEFT JOIN cust_orders co ON co.customer_id = c.customer_id
ORDER BY orders_count DESC
LIMIT 30;

-- 2. CASE: ценовой уровень товара
SELECT product_name,
       price,
       CASE
           WHEN price < 50000             THEN 'Бюджетный'
           WHEN price BETWEEN 50000 AND 150000 THEN 'Средний'
           WHEN price > 150000            THEN 'Премиум'
           ELSE 'Не определён'
       END AS price_tier
FROM products
ORDER BY price;

-- 3. CASE: перевод статусов оплаты на русский язык
SELECT payment_id,
       payment_method,
       CASE payment_status
           WHEN 'PENDING'   THEN 'Ожидает'
           WHEN 'COMPLETED' THEN 'Оплачен'
           WHEN 'FAILED'    THEN 'Ошибка'
           WHEN 'REFUNDED'  THEN 'Возвращён'
       END AS status_ru,
       amount
FROM payments
ORDER BY payment_id
LIMIT 20;

-- 4. CASE внутри агрегации: сколько заказов в каждом статусе по филиалам
--    (условная сумма вместо нескольких запросов)
SELECT b.branch_name,
       SUM(CASE WHEN o.status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered,
       SUM(CASE WHEN o.status = 'SHIPPED'   THEN 1 ELSE 0 END) AS shipped,
       SUM(CASE WHEN o.status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled,
       COUNT(*) AS total_orders
FROM orders o
JOIN branches b ON b.branch_id = o.branch_id
GROUP BY b.branch_name
ORDER BY total_orders DESC;

-- 5. CASE в ORDER BY: свой порядок сортировки статусов (не по алфавиту)
SELECT order_id, status, total_amount
FROM orders
ORDER BY CASE status
             WHEN 'NEW'       THEN 1
             WHEN 'PAID'      THEN 2
             WHEN 'SHIPPED'   THEN 3
             WHEN 'DELIVERED' THEN 4
             WHEN 'CANCELLED' THEN 5
         END,
         order_id
LIMIT 30;

-- ---------- ALTER TABLE ----------

-- 6. ALTER TABLE ADD COLUMN: уровень лояльности у клиентов
ALTER TABLE customers
    ADD COLUMN IF NOT EXISTS loyalty_level VARCHAR(10) NOT NULL DEFAULT 'BASIC';

ALTER TABLE customers
    DROP CONSTRAINT IF EXISTS chk_loyalty_level;
ALTER TABLE customers
    ADD CONSTRAINT chk_loyalty_level CHECK (loyalty_level IN ('BASIC', 'SILVER', 'GOLD'));

-- 7. ALTER TABLE ADD COLUMN: флаг «рекомендуемый товар» (потом удалим в пункте 11)
ALTER TABLE products
    ADD COLUMN IF NOT EXISTS is_featured BOOLEAN NOT NULL DEFAULT FALSE;

-- ---------- UPDATE ----------

-- 8. UPDATE с CASE и подзапросом: проставляем уровень лояльности по количеству заказов
--    Пороги можно подстроить после запроса 1, чтобы группы были не пустыми
UPDATE customers c
SET loyalty_level = CASE
        WHEN s.orders_count >= 4 THEN 'GOLD'
        WHEN s.orders_count >= 2 THEN 'SILVER'
        ELSE 'BASIC'
    END
FROM (
    SELECT customer_id, COUNT(*) AS orders_count
    FROM orders
    WHERE status <> 'CANCELLED'
    GROUP BY customer_id
) s
WHERE s.customer_id = c.customer_id;

-- Проверка: распределение уровней лояльности
SELECT loyalty_level, COUNT(*) AS customers_count
FROM customers
GROUP BY loyalty_level
ORDER BY loyalty_level;

-- 9. UPDATE: пополнение склада, если остаток ниже минимального уровня
UPDATE warehouse_stock
SET quantity   = quantity + 20,
    updated_at = CURRENT_TIMESTAMP
WHERE quantity < min_stock_level;

-- 10. UPDATE: оплата для заказов со статусом PAID, которые ещё числятся как PENDING
--     Порядок важен: сначала ставим paid_at, иначе сработает chk_paid_at
UPDATE payments
SET payment_status = 'COMPLETED',
    paid_at        = CURRENT_TIMESTAMP
WHERE payment_status = 'PENDING'
  AND order_id IN (SELECT order_id FROM orders WHERE status = 'PAID');

-- 11. UPDATE: скидка 10 % на наушники и колонки (категория 10)
--     Цена не может стать ниже себестоимости, это проверит chk_price_vs_cost
UPDATE products
SET price = ROUND(price * 0.90, 2)
WHERE category_id = 10;

-- 12. UPDATE: отметить рекомендуемые товары (топ-5 по цене, флаг из пункта 7)
UPDATE products
SET is_featured = TRUE
WHERE product_id IN (
    SELECT product_id FROM products ORDER BY price DESC LIMIT 5
);

-- ---------- DELETE ----------

-- 13. Копия таблицы отзывов: удаляем на копии, чтобы не потерять исходные данные
DROP TABLE IF EXISTS reviews_copy;
CREATE TABLE reviews_copy AS SELECT * FROM reviews;

-- 14. DELETE: удалить отзывы с оценкой 1 из копии
DELETE FROM reviews_copy
WHERE rating = 1;

-- Проверка: в копии не должно остаться оценок 1
SELECT COUNT(*) AS rating_1_left FROM reviews_copy WHERE rating = 1;

-- 15. ALTER TABLE DROP COLUMN: убираем тестовый флаг из пункта 7
--     Показывает, что колонку можно удалить без потери других данных
ALTER TABLE products
    DROP COLUMN IF EXISTS is_featured;

-- ---------- DROP TABLE ----------

-- 16. Тестовая таблица: создаём и сразу удаляем, чтобы показать DROP TABLE
CREATE TABLE IF NOT EXISTS tmp_demo_stats (
    stat_name  VARCHAR(50),
    stat_value NUMERIC
);

INSERT INTO tmp_demo_stats VALUES ('demo', 1);

DROP TABLE IF EXISTS tmp_demo_stats;

-- 17. Удаляем копию отзывов, которая больше не нужна
DROP TABLE IF EXISTS reviews_copy;