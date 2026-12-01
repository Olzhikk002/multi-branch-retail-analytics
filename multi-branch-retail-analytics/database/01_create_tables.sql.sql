CREATE TABLE cities (
    city_id     SERIAL PRIMARY KEY,
    city_name   VARCHAR(100) NOT NULL UNIQUE,
    region      VARCHAR(100) NOT NULL
);

CREATE TABLE departments (
    department_id   SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE brands (
    brand_id    SERIAL PRIMARY KEY,
    brand_name  VARCHAR(120) NOT NULL UNIQUE,
    country     VARCHAR(100)
);

CREATE TABLE categories (
    category_id         SERIAL PRIMARY KEY,
    category_name       VARCHAR(100) NOT NULL UNIQUE,
    parent_category_id  INT REFERENCES categories(category_id)
);

CREATE TABLE tags (
    tag_id    SERIAL PRIMARY KEY,
    tag_name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE discounts (
    discount_id       SERIAL PRIMARY KEY,
    discount_name     VARCHAR(120) NOT NULL,
    discount_percent  NUMERIC(5, 2) NOT NULL CHECK (discount_percent > 0 AND discount_percent <= 100),
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    is_active         BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (end_date >= start_date)
);

CREATE TABLE suppliers (
    supplier_id    SERIAL PRIMARY KEY,
    supplier_name  VARCHAR(150) NOT NULL,
    city_id        INT NOT NULL REFERENCES cities(city_id),
    contact_email  VARCHAR(120) UNIQUE,
    phone          VARCHAR(30),
    rating         NUMERIC(3, 2) NOT NULL DEFAULT 0 CHECK (rating BETWEEN 0 AND 5),
    is_active      BOOLEAN NOT NULL DEFAULT TRUE
);


CREATE TABLE branches (
    branch_id    SERIAL PRIMARY KEY,
    branch_name  VARCHAR(120) NOT NULL,
    city_id      INT NOT NULL REFERENCES cities(city_id),
    address      VARCHAR(255) NOT NULL,
    phone        VARCHAR(30),
    opened_date  DATE NOT NULL,
    is_active    BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE employees (
    employee_id    SERIAL PRIMARY KEY,
    full_name      VARCHAR(150) NOT NULL,
    email          VARCHAR(120) UNIQUE,
    phone          VARCHAR(30),
    branch_id      INT NOT NULL REFERENCES branches(branch_id),
    department_id  INT NOT NULL REFERENCES departments(department_id),
    position       VARCHAR(100) NOT NULL,
    salary         NUMERIC(12, 2) NOT NULL CHECK (salary > 0),
    hire_date      DATE NOT NULL,
    is_active      BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE warehouses (
    warehouse_id    SERIAL PRIMARY KEY,
    warehouse_name  VARCHAR(120) NOT NULL,
    branch_id       INT NOT NULL REFERENCES branches(branch_id),
    city_id         INT NOT NULL REFERENCES cities(city_id),
    address         VARCHAR(255) NOT NULL,
    capacity        INT NOT NULL CHECK (capacity > 0)
);

CREATE TABLE employee_shifts (
    shift_id      SERIAL PRIMARY KEY,
    employee_id   INT NOT NULL REFERENCES employees(employee_id) ON DELETE CASCADE,
    branch_id     INT NOT NULL REFERENCES branches(branch_id),
    shift_date    DATE NOT NULL,
    start_time    TIME NOT NULL,
    end_time      TIME NOT NULL,
    hours_worked  NUMERIC(5, 2) CHECK (hours_worked >= 0)
);

CREATE TABLE expenses (
    expense_id       SERIAL PRIMARY KEY,
    branch_id        INT NOT NULL REFERENCES branches(branch_id),
    department_id    INT REFERENCES departments(department_id),
    expense_category VARCHAR(100) NOT NULL,
    amount           NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    expense_date     DATE NOT NULL DEFAULT CURRENT_DATE,
    description      VARCHAR(255)
);


CREATE TABLE products (
    product_id    SERIAL PRIMARY KEY,
    sku           VARCHAR(40) NOT NULL UNIQUE,
    product_name  VARCHAR(200) NOT NULL,
    brand_id      INT NOT NULL REFERENCES brands(brand_id),
    category_id   INT NOT NULL REFERENCES categories(category_id),
    supplier_id   INT NOT NULL REFERENCES suppliers(supplier_id),
    price         NUMERIC(12, 2) NOT NULL CHECK (price > 0),
    cost_price    NUMERIC(12, 2) NOT NULL CHECK (cost_price >= 0),
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active     BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE product_tags (
    product_id  INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    tag_id      INT NOT NULL REFERENCES tags(tag_id) ON DELETE CASCADE,
    PRIMARY KEY (product_id, tag_id)
);

CREATE TABLE warehouse_stock (
    stock_id         SERIAL PRIMARY KEY,
    warehouse_id     INT NOT NULL REFERENCES warehouses(warehouse_id) ON DELETE CASCADE,
    product_id       INT NOT NULL REFERENCES products(product_id),
    quantity         INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    min_stock_level  INT NOT NULL DEFAULT 5 CHECK (min_stock_level >= 0),
    updated_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (warehouse_id, product_id)
);

CREATE TABLE purchase_orders (
    purchase_order_id  SERIAL PRIMARY KEY,
    supplier_id        INT NOT NULL REFERENCES suppliers(supplier_id),
    warehouse_id       INT NOT NULL REFERENCES warehouses(warehouse_id),
    employee_id        INT REFERENCES employees(employee_id),
    order_date         DATE NOT NULL DEFAULT CURRENT_DATE,
    status             VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                       CHECK (status IN ('PENDING', 'RECEIVED', 'CANCELLED')),
    total_cost         NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (total_cost >= 0)
);

CREATE TABLE purchase_order_items (
    purchase_order_item_id  SERIAL PRIMARY KEY,
    purchase_order_id       INT NOT NULL REFERENCES purchase_orders(purchase_order_id) ON DELETE CASCADE,
    product_id              INT NOT NULL REFERENCES products(product_id),
    quantity                INT NOT NULL CHECK (quantity > 0),
    unit_cost               NUMERIC(12, 2) NOT NULL CHECK (unit_cost >= 0),
    UNIQUE (purchase_order_id, product_id)
);

CREATE TABLE stock_movements (
    movement_id       SERIAL PRIMARY KEY,
    product_id        INT NOT NULL REFERENCES products(product_id),
    from_warehouse_id INT REFERENCES warehouses(warehouse_id),
    to_warehouse_id   INT REFERENCES warehouses(warehouse_id),
    movement_type     VARCHAR(20) NOT NULL CHECK (movement_type IN ('IN', 'OUT', 'TRANSFER')),
    quantity          INT NOT NULL CHECK (quantity > 0),
    movement_date     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note              VARCHAR(255)
);


CREATE TABLE customers (
    customer_id    SERIAL PRIMARY KEY,
    full_name      VARCHAR(150) NOT NULL,
    email          VARCHAR(120) UNIQUE,
    phone          VARCHAR(30),
    registered_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE customer_addresses (
    address_id   SERIAL PRIMARY KEY,
    customer_id  INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    city_id      INT NOT NULL REFERENCES cities(city_id),
    street       VARCHAR(200) NOT NULL,
    postal_code  VARCHAR(20),
    is_default   BOOLEAN NOT NULL DEFAULT FALSE
);


CREATE TABLE orders (
    order_id      SERIAL PRIMARY KEY,
    customer_id   INT NOT NULL REFERENCES customers(customer_id),
    branch_id     INT NOT NULL REFERENCES branches(branch_id),
    employee_id   INT REFERENCES employees(employee_id),
    address_id    INT REFERENCES customer_addresses(address_id),
    discount_id   INT REFERENCES discounts(discount_id),
    order_date    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(20) NOT NULL DEFAULT 'NEW'
                  CHECK (status IN ('NEW', 'PAID', 'SHIPPED', 'DELIVERED', 'CANCELLED')),
    total_amount  NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0)
);

CREATE TABLE order_items (
    order_item_id  SERIAL PRIMARY KEY,
    order_id       INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id     INT NOT NULL REFERENCES products(product_id),
    quantity       INT NOT NULL CHECK (quantity > 0),
    unit_price     NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    UNIQUE (order_id, product_id)
);

CREATE TABLE payments (
    payment_id      SERIAL PRIMARY KEY,
    order_id        INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    amount          NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    payment_method  VARCHAR(20) NOT NULL CHECK (payment_method IN ('CASH', 'CARD', 'KASPI', 'TRANSFER')),
    payment_status  VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                    CHECK (payment_status IN ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED')),
    paid_at         TIMESTAMP
);

CREATE TABLE deliveries (
    delivery_id    SERIAL PRIMARY KEY,
    order_id       INT NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE CASCADE,
    warehouse_id   INT REFERENCES warehouses(warehouse_id),
    delivery_cost  NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (delivery_cost >= 0),
    shipped_at     TIMESTAMP,
    delivered_at   TIMESTAMP,
    status         VARCHAR(20) NOT NULL DEFAULT 'PREPARING'
                   CHECK (status IN ('PREPARING', 'IN_TRANSIT', 'DELIVERED', 'FAILED'))
);

CREATE TABLE reviews (
    review_id    SERIAL PRIMARY KEY,
    customer_id  INT NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    product_id   INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    rating       INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment      VARCHAR(500),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (customer_id, product_id)
);

CREATE TABLE returns (
    return_id    SERIAL PRIMARY KEY,
    order_id     INT NOT NULL REFERENCES orders(order_id),
    customer_id  INT NOT NULL REFERENCES customers(customer_id),
    branch_id    INT NOT NULL REFERENCES branches(branch_id),
    return_date  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason       VARCHAR(255),
    status       VARCHAR(20) NOT NULL DEFAULT 'REQUESTED'
                 CHECK (status IN ('REQUESTED', 'APPROVED', 'REJECTED', 'REFUNDED'))
);

CREATE TABLE return_items (
    return_item_id  SERIAL PRIMARY KEY,
    return_id       INT NOT NULL REFERENCES returns(return_id) ON DELETE CASCADE,
    product_id      INT NOT NULL REFERENCES products(product_id),
    quantity        INT NOT NULL CHECK (quantity > 0),
    refund_amount   NUMERIC(12, 2) NOT NULL CHECK (refund_amount >= 0)
);

