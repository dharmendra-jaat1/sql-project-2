-- ============================================================================
-- PROJECT 1: E-COMMERCE REVENUE, COHORT RETENTION & RFM ANALYTICS PLATFORM
-- Dialect: PostgreSQL 15+
-- Focus: Data Modeling (3NF), Window Functions, CTEs, RFM Segmentation,
--        Cohort Retention, Market Basket Analysis, ABC Classification,
--        Stored Procedures, Triggers & Indexing Strategy
-- ============================================================================

-- Clean up existing objects for idempotent execution
DROP SCHEMA IF EXISTS ecommerce_analytics CASCADE;
CREATE SCHEMA ecommerce_analytics;
SET search_path TO ecommerce_analytics;

-- ============================================================================
-- SECTION 1: SCHEMA DEFINITION (DDL)
-- ============================================================================

CREATE TABLE marketing_campaigns (
    campaign_id     SERIAL PRIMARY KEY,
    campaign_name   VARCHAR(120) NOT NULL,
    channel         VARCHAR(50) NOT NULL CHECK (channel IN ('Paid Search', 'Social Media', 'Email', 'Affiliate', 'Organic')),
    start_date      DATE NOT NULL,
    end_date        DATE,
    budget          NUMERIC(12, 2) NOT NULL CHECK (budget >= 0)
);

CREATE TABLE customers (
    customer_id     SERIAL PRIMARY KEY,
    first_name      VARCHAR(60) NOT NULL,
    last_name       VARCHAR(60) NOT NULL,
    email           VARCHAR(120) UNIQUE NOT NULL,
    city            VARCHAR(80),
    country         VARCHAR(60) NOT NULL,
    signup_date     DATE NOT NULL,
    campaign_id     INT REFERENCES marketing_campaigns(campaign_id),
    loyalty_tier    VARCHAR(20) DEFAULT 'Bronze' CHECK (loyalty_tier IN ('Bronze', 'Silver', 'Gold', 'Platinum'))
);

CREATE TABLE categories (
    category_id     SERIAL PRIMARY KEY,
    category_name   VARCHAR(80) UNIQUE NOT NULL,
    parent_category VARCHAR(80)
);

CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    sku             VARCHAR(40) UNIQUE NOT NULL,
    product_name    VARCHAR(150) NOT NULL,
    category_id     INT NOT NULL REFERENCES categories(category_id),
    unit_cost       NUMERIC(10, 2) NOT NULL CHECK (unit_cost >= 0),
    unit_price      NUMERIC(10, 2) NOT NULL CHECK (unit_price >= unit_cost),
    stock_quantity  INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE orders (
    order_id        SERIAL PRIMARY KEY,
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    order_date      TIMESTAMP NOT NULL,
    status          VARCHAR(20) NOT NULL CHECK (status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled', 'Returned')),
    shipping_cost   NUMERIC(8, 2) NOT NULL DEFAULT 0.00 CHECK (shipping_cost >= 0),
    discount_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (discount_amount >= 0),
    payment_method  VARCHAR(30) NOT NULL CHECK (payment_method IN ('Credit Card', 'Debit Card', 'PayPal', 'UPI', 'Apple Pay', 'Bank Transfer'))
);

CREATE TABLE order_items (
    order_item_id   SERIAL PRIMARY KEY,
    order_id        INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id      INT NOT NULL REFERENCES products(product_id),
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      NUMERIC(10, 2) NOT NULL CHECK (unit_price >= 0),
    unit_cost       NUMERIC(10, 2) NOT NULL CHECK (unit_cost >= 0)
);

CREATE TABLE product_reviews (
    review_id       SERIAL PRIMARY KEY,
    product_id      INT NOT NULL REFERENCES products(product_id),
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    rating          SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text     TEXT,
    review_date     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (product_id, customer_id)
);

-- ============================================================================
-- SECTION 2: PERFORMANCE INDEXES
-- ============================================================================

CREATE INDEX idx_orders_customer_date ON orders (customer_id, order_date DESC);
CREATE INDEX idx_orders_status_date   ON orders (status, order_date) WHERE status IN ('Shipped', 'Delivered');
CREATE INDEX idx_order_items_order    ON order_items (order_id);
CREATE INDEX idx_order_items_product  ON order_items (product_id);
CREATE INDEX idx_customers_signup     ON customers (signup_date);
CREATE INDEX idx_products_category    ON products (category_id) INCLUDE (unit_price, unit_cost);

-- ============================================================================
-- SECTION 3: REALISTIC SEED DATA (DML)
-- ============================================================================

INSERT INTO marketing_campaigns (campaign_name, channel, start_date, end_date, budget) VALUES
('New Year Tech Blast',      'Paid Search',  '2025-01-01', '2025-02-15', 18000.00),
('Spring Lifestyle Launch',  'Social Media', '2025-03-01', '2025-04-30', 12500.00),
('VIP Loyalty Winback',      'Email',        '2025-04-01', '2025-06-30',  4000.00),
('Creator Affiliate Program','Affiliate',    '2025-01-15', '2025-06-30',  9500.00),
('Organic SEO Evergreen',    'Organic',      '2025-01-01', NULL,          1500.00);

INSERT INTO categories (category_name, parent_category) VALUES
('Laptops & Audio',   'Electronics'),
('Smart Accessories', 'Electronics'),
('Home Office',       'Furniture'),
('Fitness Gear',      'Wellness'),
('Specialty Coffee',  'Lifestyle');

INSERT INTO products (sku, product_name, category_id, unit_cost, unit_price, stock_quantity) VALUES
('EL-LAP-01', 'ProBook Ultra 14 Laptop',          1, 780.00, 1199.00, 35),
('EL-AUD-02', 'QuietWave ANC Headphones',         1, 110.00,  249.00, 90),
('EL-ACC-03', 'ThunderDock USB-C Hub',            2,  28.00,   79.00, 140),
('EL-ACC-04', 'MagCharge 3-in-1 Wireless Stand',  2,  22.00,   65.00, 120),
('HO-CHR-05', 'ErgoMesh Executive Chair',         3, 210.00,  449.00, 28),
('HO-DSK-06', 'FlexLift Standing Desk Mat',       3,  19.00,   54.00, 110),
('HO-LMP-07', 'LumiBar Monitor Light Bar',        3,  24.00,   69.00, 95),
('FT-MAT-08', 'GripPro Alignment Yoga Mat',       4,  18.00,   58.00, 160),
('FT-KTL-09', 'CastIron 16kg Kettlebell',         4,  30.00,   75.00, 75),
('CF-GRN-10', 'Precision Burr Coffee Grinder',    5,  62.00,  145.00, 60),
('CF-BNS-11', 'Single-Origin Ethiopian Roast 1kg',5,  14.00,   36.00, 200),
('EL-KEY-12', 'TactilePro Mechanical Keyboard',   2,  55.00,  139.00, 85);

INSERT INTO customers (first_name, last_name, email, city, country, signup_date, campaign_id, loyalty_tier) VALUES
('Aarav',   'Sharma',    'aarav.sharma@example.com',    'Bengaluru', 'India',          '2025-01-05', 1, 'Platinum'),
('Maya',    'Patel',     'maya.patel@example.com',      'Mumbai',    'India',          '2025-01-12', 1, 'Gold'),
('Liam',    'OConnor',   'liam.oconnor@example.com',    'Dublin',    'Ireland',        '2025-01-18', 4, 'Gold'),
('Sophia',  'Chen',      'sophia.chen@example.com',     'Singapore', 'Singapore',      '2025-01-25', 5, 'Platinum'),
('Noah',    'Williams',  'noah.williams@example.com',   'Austin',    'USA',            '2025-02-03', 1, 'Silver'),
('Emma',    'Dubois',    'emma.dubois@example.com',     'Lyon',      'France',         '2025-02-10', 4, 'Silver'),
('Rohan',   'Mehta',     'rohan.mehta@example.com',     'Jaipur',    'India',          '2025-02-19', 5, 'Gold'),
('Olivia',  'Martinez',  'olivia.martinez@example.com', 'Madrid',    'Spain',          '2025-03-04', 2, 'Silver'),
('Ethan',   'Kim',       'ethan.kim@example.com',       'Seoul',     'South Korea',    '2025-03-11', 2, 'Gold'),
('Ava',     'Mueller',   'ava.mueller@example.com',     'Berlin',    'Germany',        '2025-03-22', 2, 'Bronze'),
('Kabir',   'Verma',     'kabir.verma@example.com',     'Delhi',     'India',          '2025-04-02', 3, 'Silver'),
('Chloe',   'Bennett',   'chloe.bennett@example.com',   'London',    'United Kingdom', '2025-04-14', 3, 'Bronze'),
('Lucas',   'Silva',     'lucas.silva@example.com',     'Sao Paulo', 'Brazil',         '2025-05-05', 4, 'Bronze'),
('Zara',    'Al-Mansoor','zara.almansoor@example.com',  'Dubai',     'UAE',            '2025-05-16', 2, 'Silver'),
('Daniel',  'Brooks',    'daniel.brooks@example.com',   'Toronto',   'Canada',         '2025-06-01', 5, 'Bronze');

-- Orders spanning Jan 2025 through Jun 2025 for cohort, trend, and RFM analysis
INSERT INTO orders (customer_id, order_date, status, shipping_cost, discount_amount, payment_method) VALUES
-- January 2025
(1,  '2025-01-06 10:15:00', 'Delivered', 0.00,  50.00, 'Credit Card'),
(2,  '2025-01-14 14:30:00', 'Delivered', 10.00,  0.00, 'UPI'),
(3,  '2025-01-19 09:45:00', 'Delivered', 15.00, 20.00, 'PayPal'),
(4,  '2025-01-26 18:20:00', 'Delivered', 0.00,  30.00, 'Credit Card'),
-- February 2025
(1,  '2025-02-04 11:00:00', 'Delivered', 0.00,   0.00, 'Credit Card'),
(5,  '2025-02-05 16:10:00', 'Delivered', 12.00,  0.00, 'Apple Pay'),
(6,  '2025-02-12 13:25:00', 'Delivered', 15.00, 10.00, 'Debit Card'),
(2,  '2025-02-18 20:05:00', 'Delivered', 0.00,  15.00, 'UPI'),
(7,  '2025-02-20 12:40:00', 'Delivered', 0.00,  25.00, 'Credit Card'),
(4,  '2025-02-25 08:50:00', 'Delivered', 0.00,   0.00, 'Credit Card'),
-- March 2025
(8,  '2025-03-05 15:15:00', 'Delivered', 12.00,  0.00, 'PayPal'),
(3,  '2025-03-09 19:00:00', 'Delivered', 0.00,  10.00, 'PayPal'),
(9,  '2025-03-12 10:30:00', 'Delivered', 0.00,  40.00, 'Credit Card'),
(1,  '2025-03-18 14:45:00', 'Delivered', 0.00,  15.00, 'Credit Card'),
(10, '2025-03-24 17:20:00', 'Cancelled', 10.00,  0.00, 'Debit Card'),
(7,  '2025-03-28 09:15:00', 'Delivered', 0.00,   0.00, 'UPI'),
-- April 2025
(11, '2025-04-03 11:30:00', 'Delivered', 10.00, 10.00, 'UPI'),
(4,  '2025-04-09 16:50:00', 'Delivered', 0.00,  20.00, 'Credit Card'),
(12, '2025-04-15 13:10:00', 'Delivered', 12.00,  0.00, 'Apple Pay'),
(5,  '2025-04-21 18:00:00', 'Returned',  12.00,  0.00, 'Apple Pay'),
(2,  '2025-04-26 21:15:00', 'Delivered', 0.00,  10.00, 'UPI'),
-- May 2025
(13, '2025-05-06 12:00:00', 'Delivered', 15.00,  0.00, 'Credit Card'),
(1,  '2025-05-11 09:20:00', 'Delivered', 0.00,  25.00, 'Credit Card'),
(9,  '2025-05-14 15:40:00', 'Delivered', 0.00,   0.00, 'Credit Card'),
(14, '2025-05-18 19:30:00', 'Delivered', 0.00,  15.00, 'Apple Pay'),
(7,  '2025-05-24 11:10:00', 'Delivered', 0.00,  10.00, 'UPI'),
(8,  '2025-05-29 14:05:00', 'Delivered', 10.00,  0.00, 'PayPal'),
-- June 2025
(15, '2025-06-02 10:00:00', 'Delivered', 12.00,  0.00, 'Credit Card'),
(4,  '2025-06-07 13:45:00', 'Delivered', 0.00,  35.00, 'Credit Card'),
(1,  '2025-06-12 17:30:00', 'Shipped',   0.00,  10.00, 'Credit Card'),
(11, '2025-06-15 11:25:00', 'Delivered', 0.00,   0.00, 'UPI'),
(14, '2025-06-19 20:10:00', 'Shipped',   0.00,  20.00, 'Apple Pay'),
(3,  '2025-06-22 15:00:00', 'Delivered', 0.00,   0.00, 'PayPal');

INSERT INTO order_items (order_id, product_id, quantity, unit_price, unit_cost) VALUES
-- Order 1: Laptop + USB-C Hub + Mechanical Keyboard (Classic Tech Bundle)
(1,  1, 1, 1199.00, 780.00), (1,  3, 1,   79.00,  28.00), (1, 12, 1,  139.00,  55.00),
-- Order 2: Headphones + Wireless Stand
(2,  2, 1,  249.00, 110.00), (2,  4, 1,   65.00,  22.00),
-- Order 3: Ergo Chair + Monitor Light Bar
(3,  5, 1,  449.00, 210.00), (3,  7, 1,   69.00,  24.00),
-- Order 4: Laptop + USB-C Hub + Monitor Light Bar
(4,  1, 1, 1199.00, 780.00), (4,  3, 1,   79.00,  28.00), (4,  7, 1,   69.00,  24.00),
-- Order 5: Coffee Grinder + Coffee Beans
(5, 10, 1,  145.00,  62.00), (5, 11, 2,   36.00,  14.00),
-- Order 6: Yoga Mat + Kettlebell
(6,  8, 1,   58.00,  18.00), (6,  9, 1,   75.00,  30.00),
-- Order 7: Headphones + Mechanical Keyboard
(7,  2, 1,  249.00, 110.00), (7, 12, 1,  139.00,  55.00),
-- Order 8: Standing Desk Mat + Monitor Light Bar
(8,  6, 1,   54.00,  19.00), (8,  7, 1,   69.00,  24.00),
-- Order 9: Ergo Chair + Standing Desk Mat
(9,  5, 1,  449.00, 210.00), (9,  6, 1,   54.00,  19.00),
-- Order 10: Coffee Beans
(10,11, 3,   36.00,  14.00),
-- Order 11: Yoga Mat + Wireless Stand
(11, 8, 1,   58.00,  18.00), (11, 4, 1,   65.00,  22.00),
-- Order 12: Coffee Grinder + Coffee Beans
(12,10, 1,  145.00,  62.00), (12,11, 2,   36.00,  14.00),
-- Order 13: Laptop + USB-C Hub + Headphones
(13, 1, 1, 1199.00, 780.00), (13, 3, 1,   79.00,  28.00), (13, 2, 1,  249.00, 110.00),
-- Order 14: Coffee Beans + Wireless Stand
(14,11, 2,   36.00,  14.00), (14, 4, 1,   65.00,  22.00),
-- Order 15 (Cancelled): Kettlebell
(15, 9, 1,   75.00,  30.00),
-- Order 16: Mechanical Keyboard + Monitor Light Bar
(16,12, 1,  139.00,  55.00), (16, 7, 1,   69.00,  24.00),
-- Order 17: Headphones + USB-C Hub
(17, 2, 1,  249.00, 110.00), (17, 3, 1,   79.00,  28.00),
-- Order 18: Ergo Chair + Standing Desk Mat + Monitor Light Bar
(18, 5, 1,  449.00, 210.00), (18, 6, 1,   54.00,  19.00), (18, 7, 1,   69.00,  24.00),
-- Order 19: Yoga Mat
(19, 8, 2,   58.00,  18.00),
-- Order 20 (Returned): Headphones
(20, 2, 1,  249.00, 110.00),
-- Order 21: Coffee Grinder + Coffee Beans
(21,10, 1,  145.00,  62.00), (21,11, 2,   36.00,  14.00),
-- Order 22: Mechanical Keyboard + USB-C Hub
(22,12, 1,  139.00,  55.00), (22, 3, 1,   79.00,  28.00),
-- Order 23: Ergo Chair + Standing Desk Mat
(23, 5, 1,  449.00, 210.00), (23, 6, 1,   54.00,  19.00),
-- Order 24: Mechanical Keyboard + Monitor Light Bar
(24,12, 1,  139.00,  55.00), (24, 7, 1,   69.00,  24.00),
-- Order 25: Laptop + USB-C Hub
(25, 1, 1, 1199.00, 780.00), (25, 3, 1,   79.00,  28.00),
-- Order 26: Coffee Beans + Coffee Grinder
(26,11, 3,   36.00,  14.00), (26,10, 1,  145.00,  62.00),
-- Order 27: Kettlebell + Yoga Mat
(27, 9, 1,   75.00,  30.00), (27, 8, 1,   58.00,  18.00),
-- Order 28: Headphones + Wireless Stand
(28, 2, 1,  249.00, 110.00), (28, 4, 1,   65.00,  22.00),
-- Order 29: Mechanical Keyboard + Wireless Stand + Coffee Beans
(29,12, 1,  139.00,  55.00), (29, 4, 1,   65.00,  22.00), (29,11, 2,   36.00,  14.00),
-- Order 30: Coffee Beans
(30,11, 4,   36.00,  14.00),
-- Order 31: Standing Desk Mat + Monitor Light Bar
(31, 6, 1,   54.00,  19.00), (31, 7, 1,   69.00,  24.00),
-- Order 32: Headphones + Mechanical Keyboard
(32, 2, 1,  249.00, 110.00), (32,12, 1,  139.00,  55.00),
-- Order 33: Coffee Beans + Kettlebell
(33,11, 2,   36.00,  14.00), (33, 9, 1,   75.00,  30.00);

INSERT INTO product_reviews (product_id, customer_id, rating, review_text, review_date) VALUES
(1,  1, 5, 'Blazing fast performance and crisp display.',     '2025-01-15 10:00:00'),
(1,  4, 5, 'Best ultrabook for data work on the go.',         '2025-02-02 12:30:00'),
(2,  2, 4, 'Great noise cancellation, slightly snug fit.',    '2025-01-22 15:00:00'),
(5,  3, 5, 'Saved my lower back during 10-hour days.',        '2025-02-01 09:00:00'),
(10, 1, 5, 'Consistent grind size for pour-over and espresso.','2025-02-14 08:30:00'),
(11, 4, 5, 'Bright floral notes; reordering every month.',    '2025-03-02 11:45:00'),
(12, 9, 4, 'Solid tactile feedback and sturdy aluminum body.','2025-05-20 16:00:00');

-- ============================================================================
-- SECTION 4: REUSABLE ANALYTICAL VIEWS (SEMANTIC LAYER)
-- ============================================================================

-- Valid completed revenue line-item view (excludes Cancelled & Returned orders)
CREATE OR REPLACE VIEW vw_completed_order_facts AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    DATE_TRUNC('month', o.order_date)::DATE AS order_month,
    o.status,
    o.payment_method,
    oi.product_id,
    p.sku,
    p.product_name,
    c.category_name,
    oi.quantity,
    oi.unit_price,
    oi.unit_cost,
    (oi.quantity * oi.unit_price) AS gross_item_revenue,
    (oi.quantity * oi.unit_cost)  AS item_cogs,
    (oi.quantity * (oi.unit_price - oi.unit_cost)) AS gross_profit
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p     ON p.product_id = oi.product_id
JOIN categories c   ON c.category_id = p.category_id
WHERE o.status IN ('Shipped', 'Delivered');

-- Order-level financial summary view (allocates order-level discounts accurately)
CREATE OR REPLACE VIEW vw_order_financials AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    DATE_TRUNC('month', o.order_date)::DATE AS order_month,
    o.status,
    SUM(oi.quantity * oi.unit_price) AS gross_merchandise_value,
    o.discount_amount,
    SUM(oi.quantity * oi.unit_price) - o.discount_amount AS net_revenue,
    SUM(oi.quantity * oi.unit_cost) AS total_cogs,
    (SUM(oi.quantity * oi.unit_price) - o.discount_amount) - SUM(oi.quantity * oi.unit_cost) AS net_profit,
    SUM(oi.quantity) AS total_units
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status IN ('Shipped', 'Delivered')
GROUP BY o.order_id, o.customer_id, o.order_date, o.status, o.discount_amount;

-- ============================================================================
-- SECTION 5: STORED PROCEDURE & TRIGGER (OPERATIONAL ENGINEERING)
-- ============================================================================

-- Trigger: Automatically upgrade customer loyalty tier based on cumulative net spend
CREATE OR REPLACE FUNCTION fn_update_loyalty_tier()
RETURNS TRIGGER AS $$
DECLARE
    v_total_spend NUMERIC(12, 2);
    v_new_tier    VARCHAR(20);
BEGIN
    IF NEW.status IN ('Shipped', 'Delivered') THEN
        SELECT COALESCE(SUM(net_revenue), 0)
        INTO v_total_spend
        FROM ecommerce_analytics.vw_order_financials
        WHERE customer_id = NEW.customer_id;

        v_new_tier := CASE
            WHEN v_total_spend >= 2000 THEN 'Platinum'
            WHEN v_total_spend >= 1000 THEN 'Gold'
            WHEN v_total_spend >= 300  THEN 'Silver'
            ELSE 'Bronze'
        END;

        UPDATE ecommerce_analytics.customers
        SET loyalty_tier = v_new_tier
        WHERE customer_id = NEW.customer_id
          AND loyalty_tier <> v_new_tier;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_after_order_status_loyalty
AFTER INSERT OR UPDATE OF status ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_update_loyalty_tier();

-- Stored Procedure: Place an order atomically with stock lock & validation
CREATE OR REPLACE PROCEDURE sp_place_single_item_order(
    p_customer_id    INT,
    p_product_id     INT,
    p_quantity       INT,
    p_payment_method VARCHAR(30),
    p_discount       NUMERIC(10, 2) DEFAULT 0.00
)
LANGUAGE plpgsql AS $$
DECLARE
    v_stock      INT;
    v_price      NUMERIC(10, 2);
    v_cost       NUMERIC(10, 2);
    v_order_id   INT;
BEGIN
    -- Lock product row to prevent race conditions / overselling
    SELECT stock_quantity, unit_price, unit_cost
    INTO v_stock, v_price, v_cost
    FROM ecommerce_analytics.products
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product ID % does not exist.', p_product_id;
    END IF;

    IF v_stock < p_quantity THEN
        RAISE EXCEPTION 'Insufficient stock for product ID %. Requested: %, Available: %',
            p_product_id, p_quantity, v_stock;
    END IF;

    -- Create order header
    INSERT INTO ecommerce_analytics.orders (customer_id, order_date, status, shipping_cost, discount_amount, payment_method)
    VALUES (p_customer_id, CURRENT_TIMESTAMP, 'Processing', 0.00, p_discount, p_payment_method)
    RETURNING order_id INTO v_order_id;

    -- Insert line item
    INSERT INTO ecommerce_analytics.order_items (order_id, product_id, quantity, unit_price, unit_cost)
    VALUES (v_order_id, p_product_id, p_quantity, v_price, v_cost);

    -- Decrement stock
    UPDATE ecommerce_analytics.products
    SET stock_quantity = stock_quantity - p_quantity
    WHERE product_id = p_product_id;

    RAISE NOTICE 'Order % created successfully for customer %.', v_order_id, p_customer_id;
END;
$$;

-- ============================================================================
-- SECTION 6: EXECUTIVE & ADVANCED ANALYTICAL QUERIES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- QUERY 1: Monthly Revenue, Profit Margin, MoM Growth % & Running Total
-- Techniques: CTE, Window Functions (LAG, SUM OVER)
-- ----------------------------------------------------------------------------
WITH monthly_kpis AS (
    SELECT
        order_month,
        COUNT(DISTINCT order_id)    AS total_orders,
        COUNT(DISTINCT customer_id) AS active_customers,
        SUM(net_revenue)            AS monthly_revenue,
        SUM(net_profit)             AS monthly_profit,
        ROUND(AVG(net_revenue), 2)  AS avg_order_value
    FROM vw_order_financials
    GROUP BY order_month
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    total_orders,
    active_customers,
    monthly_revenue,
    monthly_profit,
    ROUND((monthly_profit / NULLIF(monthly_revenue, 0)) * 100, 2) AS profit_margin_pct,
    avg_order_value,
    ROUND(
        ((monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY order_month))
         / NULLIF(LAG(monthly_revenue) OVER (ORDER BY order_month), 0)) * 100,
        2
    ) AS mom_revenue_growth_pct,
    SUM(monthly_revenue) OVER (ORDER BY order_month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS ytd_cumulative_revenue
FROM monthly_kpis
ORDER BY order_month;

-- ----------------------------------------------------------------------------
-- QUERY 2: Customer Cohort Retention Matrix (Month-by-Month)
-- Techniques: Multi-step CTEs, Date Math, Conditional Aggregation (Pivot)
-- ----------------------------------------------------------------------------
WITH customer_cohorts AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_date))::DATE AS cohort_month
    FROM vw_order_financials
    GROUP BY customer_id
),
cohort_activity AS (
    SELECT
        cc.cohort_month,
        f.customer_id,
        (EXTRACT(YEAR FROM AGE(f.order_month, cc.cohort_month)) * 12
         + EXTRACT(MONTH FROM AGE(f.order_month, cc.cohort_month)))::INT AS month_index
    FROM customer_cohorts cc
    JOIN vw_order_financials f ON f.customer_id = cc.customer_id
    GROUP BY cc.cohort_month, f.customer_id, month_index
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_size
    FROM customer_cohorts
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(ca.cohort_month, 'YYYY-MM') AS cohort_month,
    cs.cohort_size,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 0 THEN customer_id END) / cs.cohort_size, 1) AS m0_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 1 THEN customer_id END) / cs.cohort_size, 1) AS m1_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 2 THEN customer_id END) / cs.cohort_size, 1) AS m2_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 3 THEN customer_id END) / cs.cohort_size, 1) AS m3_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 4 THEN customer_id END) / cs.cohort_size, 1) AS m4_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_index = 5 THEN customer_id END) / cs.cohort_size, 1) AS m5_pct
FROM cohort_activity ca
JOIN cohort_sizes cs ON cs.cohort_month = ca.cohort_month
GROUP BY ca.cohort_month, cs.cohort_size
ORDER BY ca.cohort_month;

-- ----------------------------------------------------------------------------
-- QUERY 3: RFM (Recency, Frequency, Monetary) Customer Segmentation
-- Techniques: NTILE Window Functions, Business Rule Classification
-- ----------------------------------------------------------------------------
WITH reference_date AS (
    SELECT MAX(order_date)::DATE + INTERVAL '1 day' AS analysis_date
    FROM vw_order_financials
),
customer_rfm_raw AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.country,
        (r.analysis_date::DATE - MAX(f.order_date)::DATE) AS recency_days,
        COUNT(DISTINCT f.order_id)                        AS frequency,
        ROUND(SUM(f.net_revenue), 2)                      AS monetary_value
    FROM customers c
    JOIN vw_order_financials f ON f.customer_id = c.customer_id
    CROSS JOIN reference_date r
    GROUP BY c.customer_id, c.first_name, c.last_name, c.country, r.analysis_date
),
rfm_scores AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recency_days DESC)  AS r_score, -- Lower recency days = Higher score (4)
        NTILE(4) OVER (ORDER BY frequency ASC)      AS f_score, -- Higher frequency = Higher score (4)
        NTILE(4) OVER (ORDER BY monetary_value ASC) AS m_score  -- Higher spend = Higher score (4)
    FROM customer_rfm_raw
)
SELECT
    customer_id,
    customer_name,
    country,
    recency_days,
    frequency,
    monetary_value,
    CONCAT(r_score, f_score, m_score) AS rfm_code,
    CASE
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN f_score >= 3 AND m_score >= 2                  THEN 'Loyal Customers'
        WHEN r_score >= 3 AND f_score <= 2                  THEN 'Recent / Promising'
        WHEN r_score <= 2 AND m_score >= 3                  THEN 'At-Risk High Value'
        ELSE 'Hibernating / Needs Attention'
    END AS customer_segment
FROM rfm_scores
ORDER BY monetary_value DESC;

-- ----------------------------------------------------------------------------
-- QUERY 4: Market Basket Analysis (Frequently Bought Together Pairs)
-- Techniques: Self-Join, Support & Lift Metrics
-- ----------------------------------------------------------------------------
WITH total_orders AS (
    SELECT COUNT(DISTINCT order_id)::NUMERIC AS n_orders
    FROM vw_completed_order_facts
),
product_orders AS (
    SELECT product_id, product_name, COUNT(DISTINCT order_id) AS prod_order_count
    FROM vw_completed_order_facts
    GROUP BY product_id, product_name
),
pair_counts AS (
    SELECT
        a.product_id   AS prod_a_id,
        a.product_name AS product_a,
        b.product_id   AS prod_b_id,
        b.product_name AS product_b,
        COUNT(DISTINCT a.order_id) AS co_occurrence_orders
    FROM vw_completed_order_facts a
    JOIN vw_completed_order_facts b
      ON a.order_id = b.order_id
     AND a.product_id < b.product_id
    GROUP BY a.product_id, a.product_name, b.product_id, b.product_name
)
SELECT
    pc.product_a,
    pc.product_b,
    pc.co_occurrence_orders,
    ROUND((pc.co_occurrence_orders / t.n_orders) * 100, 2) AS support_pct,
    ROUND((pc.co_occurrence_orders::NUMERIC / pa.prod_order_count) * 100, 1) AS confidence_a_to_b_pct,
    ROUND(
        (pc.co_occurrence_orders / t.n_orders)
        / ((pa.prod_order_count / t.n_orders) * (pb.prod_order_count / t.n_orders)),
        2
    ) AS lift_score
FROM pair_counts pc
JOIN product_orders pa ON pa.product_id = pc.prod_a_id
JOIN product_orders pb ON pb.product_id = pc.prod_b_id
CROSS JOIN total_orders t
WHERE pc.co_occurrence_orders >= 2
ORDER BY co_occurrence_orders DESC, lift_score DESC;

-- ----------------------------------------------------------------------------
-- QUERY 5: ABC Inventory & Revenue Pareto Analysis (80/20 Rule)
-- Techniques: Cumulative Distribution Window Function
-- ----------------------------------------------------------------------------
WITH product_sales AS (
    SELECT
        product_id,
        sku,
        product_name,
        category_name,
        SUM(quantity)           AS units_sold,
        SUM(gross_item_revenue) AS total_revenue,
        SUM(gross_profit)       AS total_profit
    FROM vw_completed_order_facts
    GROUP BY product_id, sku, product_name, category_name
),
pareto_calc AS (
    SELECT
        *,
        SUM(total_revenue) OVER () AS grand_total_revenue,
        SUM(total_revenue) OVER (ORDER BY total_revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_revenue
    FROM product_sales
)
SELECT
    sku,
    product_name,
    category_name,
    units_sold,
    total_revenue,
    total_profit,
    ROUND((total_profit / NULLIF(total_revenue, 0)) * 100, 1) AS gross_margin_pct,
    ROUND((running_revenue / grand_total_revenue) * 100, 2)   AS cumulative_revenue_pct,
    CASE
        WHEN (running_revenue / grand_total_revenue) <= 0.75 THEN 'Class A (Core Revenue Drivers)'
        WHEN (running_revenue / grand_total_revenue) <= 0.92 THEN 'Class B (Moderate Performers)'
        ELSE 'Class C (Long Tail)'
    END AS abc_class
FROM pareto_calc
ORDER BY total_revenue DESC;

-- ----------------------------------------------------------------------------
-- QUERY 6: Marketing Channel ROI & Customer Acquisition Cost (CAC) vs LTV
-- Techniques: Multi-table Aggregation, Attribution Modeling
-- ----------------------------------------------------------------------------
WITH customer_ltv AS (
    SELECT
        c.customer_id,
        c.campaign_id,
        COALESCE(SUM(f.net_revenue), 0) AS ltv_revenue,
        COALESCE(SUM(f.net_profit), 0)  AS ltv_profit
    FROM customers c
    LEFT JOIN vw_order_financials f ON f.customer_id = c.customer_id
    GROUP BY c.customer_id, c.campaign_id
)
SELECT
    mc.campaign_name,
    mc.channel,
    mc.budget,
    COUNT(cl.customer_id) AS acquired_customers,
    ROUND(mc.budget / NULLIF(COUNT(cl.customer_id), 0), 2) AS cac,
    ROUND(AVG(cl.ltv_revenue), 2)                          AS avg_customer_ltv,
    ROUND(SUM(cl.ltv_revenue), 2)                          AS attributed_revenue,
    ROUND(SUM(cl.ltv_profit), 2)                           AS attributed_profit,
    ROUND((SUM(cl.ltv_revenue) / NULLIF(mc.budget, 0)), 2) AS roas_multiplier
FROM marketing_campaigns mc
LEFT JOIN customer_ltv cl ON cl.campaign_id = mc.campaign_id
GROUP BY mc.campaign_id, mc.campaign_name, mc.channel, mc.budget
ORDER BY roas_multiplier DESC NULLS LAST;
