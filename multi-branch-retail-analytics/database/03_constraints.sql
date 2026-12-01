-- =====================================================
-- 03_constraints.sql
-- Кейс 25: TechMarket — дополнительные ограничения и индексы
-- Все команды ALTER TABLE здесь, поэтому файл можно запускать повторно
-- =====================================================

-- ---------- 1. ОГРАНИЧЕНИЯ ЦЕЛОСТНОСТИ (ALTER TABLE ... ADD CONSTRAINT) ----------

-- Цена продажи не может быть ниже себестоимости
ALTER TABLE products DROP CONSTRAINT IF EXISTS chk_price_vs_cost;
ALTER TABLE products
    ADD CONSTRAINT chk_price_vs_cost CHECK (price >= cost_price);

-- Смена сотрудника: конец позже начала
ALTER TABLE employee_shifts DROP CONSTRAINT IF EXISTS chk_shift_time;
ALTER TABLE employee_shifts
    ADD CONSTRAINT chk_shift_time CHECK (end_time > start_time);

-- Логика движения товара по типу
ALTER TABLE stock_movements DROP CONSTRAINT IF EXISTS chk_movement_logic;
ALTER TABLE stock_movements
    ADD CONSTRAINT chk_movement_logic CHECK (
        (movement_type = 'IN'       AND from_warehouse_id IS NULL     AND to_warehouse_id IS NOT NULL)
     OR (movement_type = 'OUT'      AND from_warehouse_id IS NOT NULL AND to_warehouse_id IS NULL)
     OR (movement_type = 'TRANSFER' AND from_warehouse_id IS NOT NULL AND to_warehouse_id IS NOT NULL
                                    AND from_warehouse_id <> to_warehouse_id)
    );

-- Дата оплаты обязательна для успешных и возвращённых платежей
ALTER TABLE payments DROP CONSTRAINT IF EXISTS chk_paid_at;
ALTER TABLE payments
    ADD CONSTRAINT chk_paid_at CHECK (
        payment_status IN ('PENDING', 'FAILED') OR paid_at IS NOT NULL
    );

-- Доставленный заказ обязан иметь дату доставки, и она не раньше отправки
ALTER TABLE deliveries DROP CONSTRAINT IF EXISTS chk_delivery_dates;
ALTER TABLE deliveries
    ADD CONSTRAINT chk_delivery_dates CHECK (
        (status <> 'DELIVERED' OR delivered_at IS NOT NULL)
        AND (delivered_at IS NULL OR shipped_at IS NULL OR delivered_at >= shipped_at)
    );

-- Дата окончания акции не раньше начала (уже есть в CREATE TABLE, здесь — именованная версия)
ALTER TABLE discounts DROP CONSTRAINT IF EXISTS chk_discount_dates;
ALTER TABLE discounts
    ADD CONSTRAINT chk_discount_dates CHECK (end_date >= start_date);

-- Уникальность названия филиала в одном городе
ALTER TABLE branches DROP CONSTRAINT IF EXISTS uq_branch_city_name;
ALTER TABLE branches
    ADD CONSTRAINT uq_branch_city_name UNIQUE (city_id, branch_name);

-- Возврат: количество возвращённого не больше, чем всего в заказе
-- (проверяется запросом в 05_case_update_delete.sql, а не CHECK, т.к. зависит от другой таблицы)

-- ---------- 2. ИНДЕКСЫ ДЛЯ АНАЛИТИКИ ----------
-- Ускоряют JOIN и GROUP BY по большим таблицам

CREATE INDEX IF NOT EXISTS idx_orders_customer   ON orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_branch     ON orders(branch_id);
CREATE INDEX IF NOT EXISTS idx_orders_date       ON orders(order_date);
CREATE INDEX IF NOT EXISTS idx_order_items_prod  ON order_items(product_id);
CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_brand    ON products(brand_id);
CREATE INDEX IF NOT EXISTS idx_payments_order    ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_reviews_product   ON reviews(product_id);
CREATE INDEX IF NOT EXISTS idx_shifts_employee   ON employee_shifts(employee_id);

-- ---------- 3. ПРОВЕРКА ----------
-- Если какой-то ALTER упадёт, значит данные нарушают правило. Найти их можно так:

-- Цены ниже себестоимости (должно вернуть 0 строк)
SELECT product_id, price, cost_price FROM products WHERE price < cost_price;

-- Нарушения логики движений (должно вернуть 0 строк)
SELECT movement_id, movement_type, from_warehouse_id, to_warehouse_id
FROM stock_movements
WHERE NOT (
        (movement_type = 'IN'       AND from_warehouse_id IS NULL     AND to_warehouse_id IS NOT NULL)
     OR (movement_type = 'OUT'      AND from_warehouse_id IS NOT NULL AND to_warehouse_id IS NULL)
     OR (movement_type = 'TRANSFER' AND from_warehouse_id IS NOT NULL AND to_warehouse_id IS NOT NULL
                                    AND from_warehouse_id <> to_warehouse_id)
);

-- Список созданных индексов
SELECT indexname, tablename FROM pg_indexes
WHERE schemaname = 'public' AND indexname LIKE 'idx_%'
ORDER BY tablename, indexname;