-- 01. TẠO BẢNG (PostgreSQL)
-- Chạy file này trước, sau đó import 3 file CSV trong thư mục data/ vào đúng bảng.
DROP TABLE IF EXISTS orders_raw, bonus_payments, drivers CASCADE;

CREATE TABLE drivers (
    driver_id  text PRIMARY KEY,
    city       text NOT NULL,
    join_date  date NOT NULL
);

-- orders_raw giữ nguyên dữ liệu gốc, nên KHÔNG đặt khóa chính (dữ liệu có dòng trùng).
CREATE TABLE orders_raw (
    order_id   text,
    driver_id  text,
    city       text,
    created_at timestamp,
    status     text,      -- completed / cancelled / rejected
    fee        integer    -- chỉ có khi completed
);

CREATE TABLE bonus_payments (
    payment_id text PRIMARY KEY,
    driver_id  text REFERENCES drivers(driver_id),
    work_date  date,
    amount     integer
);

-- Sau khi import, kiểm tra số dòng (đối chiếu với README):
-- SELECT COUNT(*) FROM drivers;
-- SELECT COUNT(*) FROM orders_raw;
-- SELECT COUNT(*) FROM bonus_payments;
