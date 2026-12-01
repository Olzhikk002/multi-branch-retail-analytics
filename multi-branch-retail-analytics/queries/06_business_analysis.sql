-- =====================================================
-- 06_business_analysis.sql
-- Бизнес-аналитика TechMarket: 10 запросов для отчёта руководству
-- Учитываются только оплаченные и отправленные/доставленные заказы
-- =====================================================

-- 1. Топ-10 товаров по выручке
SELECT p.product_id,
       p.product_name,
       SUM(oi.quantity)                 AS units_sold,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o   ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY p.product_id, p.product_name
ORDER BY revenue DESC
LIMIT 10;

-- 2. Прибыльность категорий: выручка, себестоимость, валовая прибыль, маржа
SELECT cat.category_name,
       SUM(oi.quantity * oi.unit_price)                    AS revenue,
       SUM(oi.quantity * p.cost_price)                     AS cogs,
       SUM(oi.quantity * (oi.unit_price - p.cost_price))   AS gross_profit,
       ROUND(100.0 * SUM(oi.quantity * (oi.unit_price - p.cost_price))
             / NULLIF(SUM(oi.quantity * oi.unit_price), 0), 1) AS margin_pct
FROM order_items oi
JOIN orders o     ON o.order_id     = oi.order_id
JOIN products p   ON p.product_id   = oi.product_id
JOIN categories cat ON cat.category_id = p.category_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY cat.category_name
ORDER BY gross_profit DESC;

-- 3. P&L по филиалам: выручка − себестоимость − расходы = прибыль
--    Выручка берётся из orders.total_amount (с учётом скидки),
--    поэтому прибыль может быть немного завышена по филиалам со скидками.
WITH rev AS (
    SELECT branch_id, SUM(total_amount) AS revenue
    FROM orders
    WHERE status IN ('PAID', 'SHIPPED', 'DELIVERED')
    GROUP BY branch_id
),
cogs AS (
    SELECT o.branch_id, SUM(oi.quantity * p.cost_price) AS cogs
    FROM orders o
    JOIN order_items oi ON oi.order_id   = o.order_id
    JOIN products p     ON p.product_id  = oi.product_id
    WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
    GROUP BY o.branch_id
),
exp AS (
    SELECT branch_id, SUM(amount) AS expenses
    FROM expenses
    GROUP BY branch_id
)
SELECT b.branch_name,
       COALESCE(rev.revenue, 0)  AS revenue,
       COALESCE(cogs.cogs, 0)    AS cogs,
       COALESCE(exp.expenses, 0) AS expenses,
       COALESCE(rev.revenue, 0) - COALESCE(cogs.cogs, 0) - COALESCE(exp.expenses, 0) AS profit
FROM branches b
LEFT JOIN rev  ON rev.branch_id  = b.branch_id
LEFT JOIN cogs ON cogs.branch_id = b.branch_id
LEFT JOIN exp  ON exp.branch_id  = b.branch_id
ORDER BY profit DESC;

-- 4. Региональный средний чек: по региону адреса доставки клиента
SELECT ci.region,
       COUNT(*)                          AS orders_count,
       SUM(o.total_amount)               AS revenue,
       ROUND(AVG(o.total_amount), 2)     AS avg_check
FROM orders o
JOIN customer_addresses a ON a.address_id = o.address_id
JOIN cities ci            ON ci.city_id   = a.city_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY ci.region
ORDER BY avg_check DESC;

-- 5. Топ-продавцы: сотрудники с наибольшей выручкой
--    HAVING оставляет только тех, у кого минимум 5 заказов (отсекает случайные пики)
SELECT e.employee_id,
       e.full_name,
       e.position,
       COUNT(o.order_id)             AS orders_count,
       SUM(o.total_amount)           AS revenue,
       ROUND(AVG(o.total_amount), 2) AS avg_check
FROM orders o
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
GROUP BY e.employee_id, e.full_name, e.position
HAVING COUNT(o.order_id) >= 5
ORDER BY revenue DESC
LIMIT 10;

-- 6. RFM-анализ клиентов: давность, частота, сумма покупок
--    Точка отсчёта — последняя дата заказа в базе, а не сегодняшняя дата
WITH ref AS (
    SELECT MAX(order_date)::date AS ref_date FROM orders
),
rfm AS (
    SELECT o.customer_id,
           (SELECT ref_date FROM ref) - MAX(o.order_date)::date AS recency_days,
           COUNT(*)                                             AS frequency,
           SUM(o.total_amount)                                  AS monetary
    FROM orders o
    WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
    GROUP BY o.customer_id
)
SELECT c.full_name,
       r.recency_days,
       r.frequency,
       r.monetary,
       CASE
           WHEN r.recency_days <= 90 AND r.frequency >= 3 AND r.monetary >= 300000 THEN 'VIP'
           WHEN r.recency_days <= 90 AND r.frequency >= 2                          THEN 'Лояльный'
           WHEN r.recency_days <= 90                                               THEN 'Новый'
           ELSE 'Уходящий'
       END AS segment
FROM rfm r
JOIN customers c ON c.customer_id = r.customer_id
ORDER BY r.monetary DESC
LIMIT 20;

-- 7. Churn rate: доля клиентов, которые не покупали 90+ дней (от последней даты в базе)
WITH ref AS (
    SELECT MAX(order_date)::date AS ref_date FROM orders
),
last_order AS (
    SELECT customer_id, MAX(order_date)::date AS last_date
    FROM orders
    WHERE status <> 'CANCELLED'
    GROUP BY customer_id
)
SELECT CASE
           WHEN lo.last_date IS NULL THEN 'Никогда не покупал'
           WHEN ref.ref_date - lo.last_date > 90 THEN 'Ушёл (90+ дней)'
           ELSE 'Активен'
       END AS customer_status,
       COUNT(*) AS customers_count,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM customers c
LEFT JOIN last_order lo ON lo.customer_id = c.customer_id
CROSS JOIN ref
GROUP BY 1
ORDER BY customers_count DESC;

-- 8. Проблемные платежи: неоплаченные и failed — деньги, которые не пришли
SELECT p.payment_status,
       p.payment_method,
       COUNT(*)      AS payments_count,
       SUM(p.amount) AS amount_at_risk
FROM payments p
WHERE p.payment_status IN ('PENDING', 'FAILED')
GROUP BY p.payment_status, p.payment_method
ORDER BY amount_at_risk DESC;

-- 9. Уровень возвратов по категориям
WITH sold AS (
    SELECT p.category_id, SUM(oi.quantity) AS sold_qty
    FROM order_items oi
    JOIN orders o   ON o.order_id   = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    WHERE o.status IN ('PAID', 'SHIPPED', 'DELIVERED')
    GROUP BY p.category_id
),
ret AS (
    SELECT p.category_id,
           SUM(ri.quantity)      AS returned_qty,
           SUM(ri.refund_amount) AS refund_sum
    FROM return_items ri
    JOIN products p ON p.product_id = ri.product_id
    GROUP BY p.category_id
)
SELECT cat.category_name,
       s.sold_qty,
       COALESCE(r.returned_qty, 0) AS returned_qty,
       ROUND(100.0 * COALESCE(r.returned_qty, 0) / NULLIF(s.sold_qty, 0), 2) AS return_rate_pct,
       COALESCE(r.refund_sum, 0)   AS refund_sum
FROM sold s
JOIN categories cat ON cat.category_id = s.category_id
LEFT JOIN ret r     ON r.category_id   = s.category_id
ORDER BY return_rate_pct DESC NULLS LAST;

-- 10. Поставщики: закупки, рейтинг и количество позиций ниже минимума на складе
WITH purch AS (
    SELECT supplier_id,
           COUNT(*)        AS purchase_orders_count,
           SUM(total_cost) AS purchases_sum
    FROM purchase_orders
    WHERE status = 'RECEIVED'
    GROUP BY supplier_id
),
stock_risk AS (
    SELECT p.supplier_id,
           COUNT(*) AS low_stock_positions
    FROM warehouse_stock ws
    JOIN products p ON p.product_id = ws.product_id
    WHERE ws.quantity < ws.min_stock_level
    GROUP BY p.supplier_id
)
SELECT s.supplier_name,
       s.rating,
       COALESCE(pu.purchase_orders_count, 0) AS purchase_orders_count,
       COALESCE(pu.purchases_sum, 0)         AS purchases_sum,
       COALESCE(sr.low_stock_positions, 0)   AS low_stock_positions
FROM suppliers s
LEFT JOIN purch pu      ON pu.supplier_id = s.supplier_id
LEFT JOIN stock_risk sr ON sr.supplier_id = s.supplier_id
ORDER BY low_stock_positions DESC, s.rating DESC;