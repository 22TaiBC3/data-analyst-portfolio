-- 02. KIỂM TRA VÀ LÀM SẠCH
-- Nguyên tắc: không sửa bảng gốc, tạo VIEW orders đã sạch để luôn truy ngược được.

-- 2.1 Dòng trùng: có order_id nào xuất hiện nhiều hơn 1 lần?
SELECT created_at::date AS ngay, COUNT(*) - COUNT(DISTINCT order_id) AS so_dong_trung
FROM orders_raw
GROUP BY 1
HAVING COUNT(*) > COUNT(DISTINCT order_id)
ORDER BY 1;

-- 2.2 Tên thành phố viết bao nhiêu kiểu?
SELECT city, COUNT(*) AS so_dong, MAX(created_at)::date AS ngay_cuoi
FROM orders_raw GROUP BY city ORDER BY city;

-- 2.3 Đơn hoàn thành nhưng thiếu phí nằm ở ngày nào?
SELECT created_at::date AS ngay, COUNT(*) AS don_thieu_phi
FROM orders_raw WHERE status = 'completed' AND fee IS NULL
GROUP BY 1;

-- 2.4 Tạo view sạch
--   * SELECT DISTINCT: bỏ dòng trùng hoàn toàn.
--   * Thành phố: lấy từ bảng drivers (mỗi tài xế chỉ thuộc 1 thành phố) thay vì sửa từng kiểu viết.
--   * Phí thiếu: để NULL, không tự điền. AVG tự bỏ qua NULL.
DROP VIEW IF EXISTS driver_change, orders CASCADE;
CREATE VIEW orders AS
SELECT DISTINCT
    o.order_id, o.driver_id, d.city, o.created_at,
    o.created_at::date AS work_date,
    o.status, o.fee,
    o.created_at::time >= '09:00' AND o.created_at::time < '12:00' AS khung_thuong,
    o.created_at >= '2026-10-05'                                   AS sau_ct,
    d.city IN ('Đà Nẵng', 'Cần Thơ')                               AS co_thuong
FROM orders_raw o
JOIN drivers d USING (driver_id);

-- 2.5 Kiểm tra lại: hai số phải bằng nhau
SELECT COUNT(*) AS so_dong, COUNT(DISTINCT order_id) AS so_don FROM orders;
