# Документация базы данных TechMarket

СУБД: PostgreSQL. Все ключи: `SERIAL PRIMARY KEY`, связи через `FOREIGN KEY`.

## Справочники

### cities
Города, в которых есть филиалы и клиенты.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| city_id | SERIAL | PK | Идентификатор |
| city_name | VARCHAR(100) | NOT NULL, UNIQUE | Название города |
| region | VARCHAR(100) | NOT NULL | Область |

### departments
Отделы компании.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| department_id | SERIAL | PK | Идентификатор |
| department_name | VARCHAR(100) | NOT NULL, UNIQUE | Название отдела |

### brands
Бренды товаров.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| brand_id | SERIAL | PK | Идентификатор |
| brand_name | VARCHAR(120) | NOT NULL, UNIQUE | Название бренда |
| country | VARCHAR(100) | | Страна производителя |

### categories
Категории товаров с возможной вложенностью.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| category_id | SERIAL | PK | Идентификатор |
| category_name | VARCHAR(100) | NOT NULL, UNIQUE | Название |
| parent_category_id | INT | FK → categories.category_id | Родительская категория |

### tags
Теги товаров (например, «Хит продаж»).
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| tag_id | SERIAL | PK | Идентификатор |
| tag_name | VARCHAR(50) | NOT NULL, UNIQUE | Название тега |

### discounts
Акции и скидки.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| discount_id | SERIAL | PK | Идентификатор |
| discount_name | VARCHAR(120) | NOT NULL | Название акции |
| discount_percent | NUMERIC(5,2) | NOT NULL, CHECK 0–100 | Процент скидки |
| start_date, end_date | DATE | NOT NULL, end ≥ start | Период действия |
| is_active | BOOLEAN | NOT NULL, DEFAULT TRUE | Активна ли акция |

### suppliers
Поставщики товаров.
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| supplier_id | SERIAL | PK | Идентификатор |
| supplier_name | VARCHAR(150) | NOT NULL | Название |
| city_id | INT | NOT NULL, FK → cities | Город поставщика |
| contact_email | VARCHAR(120) | UNIQUE | Контактная почта |
| phone | VARCHAR(30) | | Телефон |
| rating | NUMERIC(3,2) | CHECK 0–5 | Рейтинг надёжности |
| is_active | BOOLEAN | DEFAULT TRUE | Работает ли с поставщиком |

## Филиалы, персонал, склады

### branches
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| branch_id | SERIAL | PK | Идентификатор |
| branch_name | VARCHAR(120) | NOT NULL | Название филиала |
| city_id | INT | NOT NULL, FK → cities | Город |
| address | VARCHAR(255) | NOT NULL | Адрес |
| phone | VARCHAR(30) | | Телефон |
| opened_date | DATE | NOT NULL | Дата открытия |
| is_active | BOOLEAN | DEFAULT TRUE | Работает ли филиал |

### employees
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| employee_id | SERIAL | PK | Идентификатор |
| full_name | VARCHAR(150) | NOT NULL | ФИО |
| email | VARCHAR(120) | UNIQUE | Почта |
| phone | VARCHAR(30) | | Телефон |
| branch_id | INT | NOT NULL, FK → branches | Филиал |
| department_id | INT | NOT NULL, FK → departments | Отдел |
| position | VARCHAR(100) | NOT NULL | Должность |
| salary | NUMERIC(12,2) | NOT NULL, CHECK > 0 | Зарплата |
| hire_date | DATE | NOT NULL | Дата найма |
| is_active | BOOLEAN | DEFAULT TRUE | Работает ли сейчас |

### employee_shifts
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| shift_id | SERIAL | PK | Идентификатор |
| employee_id | INT | NOT NULL, FK → employees | Сотрудник |
| branch_id | INT | NOT NULL, FK → branches | Филиал смены |
| shift_date | DATE | NOT NULL | Дата смены |
| start_time, end_time | TIME | NOT NULL, end > start | Время смены |
| hours_worked | NUMERIC(5,2) | CHECK ≥ 0 | Отработано часов |

### warehouses
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| warehouse_id | SERIAL | PK | Идентификатор |
| warehouse_name | VARCHAR(120) | NOT NULL | Название |
| branch_id | INT | NOT NULL, FK → branches | Филиал, к которому относится склад |
| city_id | INT | NOT NULL, FK → cities | Город |
| address | VARCHAR(255) | NOT NULL | Адрес |
| capacity | INT | NOT NULL, CHECK > 0 | Вместимость |

### expenses
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| expense_id | SERIAL | PK | Идентификатор |
| branch_id | INT | NOT NULL, FK → branches | Филиал |
| department_id | INT | FK → departments | Отдел |
| expense_category | VARCHAR(100) | NOT NULL | Категория расхода |
| amount | NUMERIC(12,2) | NOT NULL, CHECK > 0 | Сумма |
| expense_date | DATE | NOT NULL, DEFAULT today | Дата |
| description | VARCHAR(255) | | Комментарий |

## Товары и склад

### products
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| product_id | SERIAL | PK | Идентификатор |
| sku | VARCHAR(40) | NOT NULL, UNIQUE | Артикул |
| product_name | VARCHAR(200) | NOT NULL | Название |
| brand_id | INT | NOT NULL, FK → brands | Бренд |
| category_id | INT | NOT NULL, FK → categories | Категория |
| supplier_id | INT | NOT NULL, FK → suppliers | Поставщик |
| price | NUMERIC(12,2) | NOT NULL, CHECK > 0 | Цена продажи |
| cost_price | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Себестоимость |
| created_at | TIMESTAMP | NOT NULL | Дата добавления |
| is_active | BOOLEAN | DEFAULT TRUE | Продаётся ли |

### product_tags (junction, M:M)
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| product_id | INT | PK, FK → products | Товар |
| tag_id | INT | PK, FK → tags | Тег |

### warehouse_stock
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| stock_id | SERIAL | PK | Идентификатор |
| warehouse_id | INT | NOT NULL, FK → warehouses | Склад |
| product_id | INT | NOT NULL, FK → products | Товар |
| quantity | INT | NOT NULL, CHECK ≥ 0 | Остаток |
| min_stock_level | INT | NOT NULL, CHECK ≥ 0 | Минимальный остаток |
| updated_at | TIMESTAMP | NOT NULL | Дата обновления |

Уникальность: (warehouse_id, product_id).

### stock_movements
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| movement_id | SERIAL | PK | Идентификатор |
| product_id | INT | NOT NULL, FK → products | Товар |
| from_warehouse_id | INT | FK → warehouses | Откуда |
| to_warehouse_id | INT | FK → warehouses | Куда |
| movement_type | VARCHAR(20) | NOT NULL, CHECK IN (IN, OUT, TRANSFER) | Тип движения |
| quantity | INT | NOT NULL, CHECK > 0 | Количество |
| movement_date | TIMESTAMP | NOT NULL | Дата движения |
| note | VARCHAR(255) | | Комментарий |

### purchase_orders
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| purchase_order_id | SERIAL | PK | Идентификатор |
| supplier_id | INT | NOT NULL, FK → suppliers | Поставщик |
| warehouse_id | INT | NOT NULL, FK → warehouses | Склад-получатель |
| employee_id | INT | FK → employees | Кто оформил |
| order_date | DATE | NOT NULL | Дата заказа |
| status | VARCHAR(20) | CHECK IN (PENDING, RECEIVED, CANCELLED) | Статус |
| total_cost | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Сумма закупки |

### purchase_order_items
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| purchase_order_item_id | SERIAL | PK | Идентификатор |
| purchase_order_id | INT | NOT NULL, FK → purchase_orders, ON DELETE CASCADE | Закупка |
| product_id | INT | NOT NULL, FK → products | Товар |
| quantity | INT | NOT NULL, CHECK > 0 | Количество |
| unit_cost | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Цена закупки за единицу |

## Клиенты

### customers
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| customer_id | SERIAL | PK | Идентификатор |
| full_name | VARCHAR(150) | NOT NULL | ФИО |
| email | VARCHAR(120) | UNIQUE | Почта |
| phone | VARCHAR(30) | | Телефон |
| registered_at | TIMESTAMP | NOT NULL | Дата регистрации |
| loyalty_level | VARCHAR(10) | NOT NULL, DEFAULT BASIC, CHECK IN (BASIC, SILVER, GOLD) | Уровень лояльности (добавлен ALTER TABLE) |

### customer_addresses
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| address_id | SERIAL | PK | Идентификатор |
| customer_id | INT | NOT NULL, FK → customers, ON DELETE CASCADE | Клиент |
| city_id | INT | NOT NULL, FK → cities | Город |
| street | VARCHAR(200) | NOT NULL | Улица |
| postal_code | VARCHAR(20) | | Индекс |
| is_default | BOOLEAN | DEFAULT FALSE | Адрес по умолчанию |

## Продажи

### orders
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| order_id | SERIAL | PK | Идентификатор |
| customer_id | INT | NOT NULL, FK → customers | Клиент |
| branch_id | INT | NOT NULL, FK → branches | Филиал |
| employee_id | INT | FK → employees | Продавец |
| address_id | INT | FK → customer_addresses | Адрес доставки |
| discount_id | INT | FK → discounts | Применённая скидка |
| order_date | TIMESTAMP | NOT NULL | Дата заказа |
| status | VARCHAR(20) | CHECK IN (NEW, PAID, SHIPPED, DELIVERED, CANCELLED) | Статус |
| total_amount | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Итоговая сумма с учётом скидки |

### order_items (junction, M:M заказ ↔ товар)
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| order_item_id | SERIAL | PK | Идентификатор |
| order_id | INT | NOT NULL, FK → orders, ON DELETE CASCADE | Заказ |
| product_id | INT | NOT NULL, FK → products | Товар |
| quantity | INT | NOT NULL, CHECK > 0 | Количество |
| unit_price | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Цена на момент продажи |

Уникальность: (order_id, product_id).

### payments
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| payment_id | SERIAL | PK | Идентификатор |
| order_id | INT | NOT NULL, FK → orders, ON DELETE CASCADE | Заказ |
| amount | NUMERIC(12,2) | NOT NULL, CHECK > 0 | Сумма |
| payment_method | VARCHAR(20) | CHECK IN (CASH, CARD, KASPI, TRANSFER) | Способ оплаты |
| payment_status | VARCHAR(20) | CHECK IN (PENDING, COMPLETED, FAILED, REFUNDED) | Статус платежа |
| paid_at | TIMESTAMP | | Дата оплаты |

### deliveries
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| delivery_id | SERIAL | PK | Идентификатор |
| order_id | INT | NOT NULL, UNIQUE, FK → orders | Заказ (связь 1:1) |
| warehouse_id | INT | FK → warehouses | Склад отправки |
| delivery_cost | NUMERIC(10,2) | NOT NULL, CHECK ≥ 0 | Стоимость доставки |
| shipped_at | TIMESTAMP | | Дата отправки |
| delivered_at | TIMESTAMP | | Дата доставки |
| status | VARCHAR(20) | CHECK IN (PREPARING, IN_TRANSIT, DELIVERED, FAILED) | Статус доставки |

### reviews
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| review_id | SERIAL | PK | Идентификатор |
| customer_id | INT | NOT NULL, FK → customers, ON DELETE CASCADE | Автор |
| product_id | INT | NOT NULL, FK → products, ON DELETE CASCADE | Товар |
| rating | INT | NOT NULL, CHECK 1–5 | Оценка |
| comment | VARCHAR(500) | | Текст отзыва |
| created_at | TIMESTAMP | NOT NULL | Дата отзыва |

Уникальность: (customer_id, product_id).

### returns
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| return_id | SERIAL | PK | Идентификатор |
| order_id | INT | NOT NULL, FK → orders | Заказ |
| customer_id | INT | NOT NULL, FK → customers | Клиент |
| branch_id | INT | NOT NULL, FK → branches | Филиал |
| return_date | TIMESTAMP | NOT NULL | Дата возврата |
| reason | VARCHAR(255) | | Причина |
| status | VARCHAR(20) | CHECK IN (REQUESTED, APPROVED, REJECTED, REFUNDED) | Статус |

### return_items
| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| return_item_id | SERIAL | PK | Идентификатор |
| return_id | INT | NOT NULL, FK → returns, ON DELETE CASCADE | Возврат |
| product_id | INT | NOT NULL, FK → products | Товар |
| quantity | INT | NOT NULL, CHECK > 0 | Количество |
| refund_amount | NUMERIC(12,2) | NOT NULL, CHECK ≥ 0 | Сумма возврата |

---

## Связи (кратко)

- cities 1:M branches, warehouses, suppliers, customer_addresses
- branches 1:M employees, warehouses, orders, returns, expenses, employee_shifts
- categories 1:M products (+ самоссылка parent_category_id)
- brands 1:M products; suppliers 1:M products, purchase_orders
- customers 1:M orders, reviews, customer_addresses
- orders 1:M order_items, payments; orders 1:1 deliveries
- products M:M orders через order_items; products M:M tags через product_tags