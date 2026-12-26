-- 03. PHÂN TÍCH
-- Trước chương trình: 07/09-04/10 (28 ngày). Trong chương trình: 05/10-01/11 (28 ngày).

-- BẢNG NỀN: mỗi tài xế một dòng, số đơn hoàn thành trung bình mỗi ngày.
--   sang_* = khung 9-12h;  ngay_* = cả ngày (gồm cả 9-12h)
-- Chia cho 28 ngày lịch, không phải số ngày online, để tính cả việc tài xế đi làm nhiều ngày hơn.
-- Xếp nhóm theo dữ liệu TRƯỚC chương trình, để thưởng không làm tài xế đổi nhóm.
DROP VIEW IF EXISTS driver_change;
CREATE VIEW driver_change AS
WITH trung_binh_ngay AS (
    SELECT d.driver_id, d.city,
           d.city IN ('Đà Nẵng', 'Cần Thơ') AS co_thuong,
           COUNT(*) FILTER (WHERE o.khung_thuong AND NOT o.sau_ct) / 28.0 AS sang_truoc,
           COUNT(*) FILTER (WHERE o.khung_thuong AND o.sau_ct)     / 28.0 AS sang_sau,
           COUNT(*) FILTER (WHERE NOT o.sau_ct) / 28.0 AS ngay_truoc,
           COUNT(*) FILTER (WHERE o.sau_ct)     / 28.0 AS ngay_sau
    FROM drivers d
    LEFT JOIN orders o ON o.driver_id = d.driver_id AND o.status = 'completed'
    GROUP BY d.driver_id, d.city
)
SELECT *,
       CASE WHEN ngay_truoc < 3 THEN '1. Thấp'
            WHEN ngay_truoc < 7 THEN '2. Trung bình'
            ELSE '3. Cao' END AS nhom
FROM trung_binh_ngay;

-- CÂU 1. Chỉ so trước/sau thì đơn 9-12h tăng bao nhiêu?
-- Nơi có thưởng +30,1%, nhưng nơi không thưởng cũng +8,0%.
SELECT co_thuong, COUNT(*) AS tai_xe,
       ROUND(AVG(sang_truoc), 2) AS truoc,
       ROUND(AVG(sang_sau), 2)   AS sau,
       ROUND(100 * (AVG(sang_sau) / AVG(sang_truoc) - 1), 1) AS pct_tang
FROM driver_change
GROUP BY co_thuong
ORDER BY co_thuong DESC;

-- CÂU 2. Tác động thật = mức tăng nơi có thưởng - mức tăng nơi không thưởng
SELECT ROUND(AVG(sang_sau - sang_truoc) FILTER (WHERE co_thuong), 2)     AS co_thuong,
       ROUND(AVG(sang_sau - sang_truoc) FILTER (WHERE NOT co_thuong), 2) AS doi_chung,
       ROUND(AVG(sang_sau - sang_truoc) FILTER (WHERE co_thuong)
           - AVG(sang_sau - sang_truoc) FILTER (WHERE NOT co_thuong), 2) AS tac_dong
FROM driver_change;

-- CÂU 3. Tác động có chắc chắn không, và đơn có chỉ dịch từ giờ khác sang 9-12h?
-- Khoảng tin cậy 95% không chứa số 0: có cơ sở nói chương trình có tác động.
WITH muc_tang_tai_xe AS (
    SELECT '9-12h' AS khung, co_thuong, sang_sau - sang_truoc AS muc_tang FROM driver_change
    UNION ALL
    SELECT 'Cả ngày', co_thuong, ngay_sau - ngay_truoc FROM driver_change
), tom_tat AS (
    SELECT khung,
           AVG(muc_tang) FILTER (WHERE co_thuong)
         - AVG(muc_tang) FILTER (WHERE NOT co_thuong) AS tac_dong,
           SQRT(VAR_SAMP(muc_tang) FILTER (WHERE co_thuong)     / COUNT(*) FILTER (WHERE co_thuong)
              + VAR_SAMP(muc_tang) FILTER (WHERE NOT co_thuong) / COUNT(*) FILTER (WHERE NOT co_thuong)) AS sai_so
    FROM muc_tang_tai_xe
    GROUP BY khung
)
SELECT khung, ROUND(tac_dong, 2) AS tac_dong,
       ROUND(tac_dong - 1.96 * sai_so, 2) AS can_duoi,
       ROUND(tac_dong + 1.96 * sai_so, 2) AS can_tren
FROM tom_tat
ORDER BY khung;

-- CÂU 4a. Nhóm tài xế nào thật sự tăng đơn? (cả ngày, so với đúng nhóm đó ở nơi không thưởng)
WITH tom_tat AS (
    SELECT nhom,
           AVG(ngay_sau - ngay_truoc) FILTER (WHERE co_thuong)
         - AVG(ngay_sau - ngay_truoc) FILTER (WHERE NOT co_thuong) AS tac_dong,
           SQRT(VAR_SAMP(ngay_sau - ngay_truoc) FILTER (WHERE co_thuong)     / COUNT(*) FILTER (WHERE co_thuong)
              + VAR_SAMP(ngay_sau - ngay_truoc) FILTER (WHERE NOT co_thuong) / COUNT(*) FILTER (WHERE NOT co_thuong)) AS sai_so
    FROM driver_change
    GROUP BY nhom
)
SELECT nhom, ROUND(tac_dong, 2) AS tac_dong,
       ROUND(tac_dong - 1.96 * sai_so, 2) AS can_duoi,
       ROUND(tac_dong + 1.96 * sai_so, 2) AS can_tren
FROM tom_tat
ORDER BY nhom;

-- CÂU 4b. Tiền thưởng đi vào nhóm nào?
SELECT c.nhom, SUM(b.amount) AS tien_thuong,
       ROUND(100.0 * SUM(b.amount) / (SELECT SUM(amount) FROM bonus_payments), 1) AS ty_trong
FROM bonus_payments b
JOIN driver_change c ON b.driver_id = c.driver_id
GROUP BY c.nhom
ORDER BY c.nhom;

-- CÂU 4c. Chi phí cho mỗi đơn tăng thêm (120 tài xế có thưởng x 28 ngày x tác động cả ngày)
WITH tac_dong AS (
    SELECT AVG(ngay_sau - ngay_truoc) FILTER (WHERE co_thuong)
         - AVG(ngay_sau - ngay_truoc) FILTER (WHERE NOT co_thuong) AS don_tang,
           COUNT(*) FILTER (WHERE co_thuong) AS so_tai_xe
    FROM driver_change
)
SELECT ROUND(don_tang * so_tai_xe * 28) AS don_tang_them,
       (SELECT SUM(amount) FROM bonus_payments) AS tien_thuong,
       ROUND((SELECT SUM(amount) FROM bonus_payments) / (don_tang * so_tai_xe * 28)) AS dong_moi_don,
       (SELECT ROUND(AVG(fee)) FROM orders WHERE status = 'completed') AS phi_trung_binh  -- phí thu, không phải lợi nhuận
FROM tac_dong;

-- CÂU 5. Đối soát chi trả: khoản nào trả trùng hoặc không đủ điều kiện?
-- Điều kiện: trong 9-12h hoàn thành từ 4 đơn VÀ nhận từ 80% số đơn được mời.
WITH ket_qua_sang AS (
    SELECT driver_id, work_date,
           COUNT(*) FILTER (WHERE status = 'completed') AS hoan_thanh,
           1.0 * COUNT(*) FILTER (WHERE status <> 'rejected') / COUNT(*) AS ty_le_nhan
    FROM orders
    WHERE khung_thuong
    GROUP BY driver_id, work_date
), doi_soat AS (
    SELECT b.*, d.city, k.hoan_thanh, k.ty_le_nhan,
           ROW_NUMBER() OVER (PARTITION BY b.driver_id, b.work_date ORDER BY b.payment_id) AS lan_tra
    FROM bonus_payments b
    JOIN drivers d ON d.driver_id = b.driver_id
    LEFT JOIN ket_qua_sang k ON k.driver_id = b.driver_id AND k.work_date = b.work_date
)
SELECT CASE WHEN lan_tra > 1 THEN 'Trả trùng'
            WHEN COALESCE(hoan_thanh, 0) < 4 OR ty_le_nhan < 0.8 THEN 'Không đủ điều kiện'
            ELSE 'Đúng' END AS ket_qua,
       COUNT(*) AS so_khoan, SUM(amount) AS so_tien,
       STRING_AGG(DISTINCT city, ', ') AS thanh_pho,
       MIN(work_date) AS tu_ngay, MAX(work_date) AS den_ngay
FROM doi_soat
GROUP BY 1
ORDER BY 1;

-- CÂU 6. Chương trình có hiệu quả như nhau ở Đà Nẵng và Cần Thơ không?
SELECT city, COUNT(*) AS tai_xe,
       COUNT(*) FILTER (WHERE nhom = '2. Trung bình') AS tx_trung_binh,
       ROUND(AVG(ngay_sau - ngay_truoc)
             - (SELECT AVG(ngay_sau - ngay_truoc)
                FROM driver_change WHERE NOT co_thuong), 2) AS tac_dong
FROM driver_change
WHERE co_thuong
GROUP BY city
ORDER BY tac_dong DESC;
-- Cả hai thành phố đều có tác động. Chênh lệch 0,24 đơn/ngày có khoảng tin cậy 95%
-- từ -0,22 đến 0,70 (chứa số 0), nên chưa đủ cơ sở nói Đà Nẵng hiệu quả hơn.
-- Đà Nẵng cũng có nhiều tài xế nhóm Trung bình hơn, là nhóm tăng tốt nhất.

-- CÂU 7. Mốc thưởng đề xuất có vừa sức không?
-- Trước chương trình, mỗi nhóm đạt mốc 1 / 2 / 3 ở bao nhiêu % số buổi sáng có đơn mời
-- (đồng thời nhận từ 80% số đơn)?
WITH moc AS (
    SELECT * FROM (VALUES ('1. Thấp', 2, 3, 5),
                          ('2. Trung bình', 4, 6, 8),
                          ('3. Cao', 6, 8, 10)) AS m(nhom, moc_1, moc_2, moc_3)
), buoi_sang AS (
    SELECT driver_id, work_date,
           COUNT(*) FILTER (WHERE status = 'completed') AS hoan_thanh,
           1.0 * COUNT(*) FILTER (WHERE status <> 'rejected') / COUNT(*) AS ty_le_nhan
    FROM orders
    WHERE khung_thuong AND NOT sau_ct
    GROUP BY driver_id, work_date
)
SELECT m.nhom,
       ROUND(100.0 * COUNT(*) FILTER (WHERE hoan_thanh >= moc_1 AND ty_le_nhan >= 0.8) / COUNT(*)) AS pct_moc_1,
       ROUND(100.0 * COUNT(*) FILTER (WHERE hoan_thanh >= moc_2 AND ty_le_nhan >= 0.8) / COUNT(*)) AS pct_moc_2,
       ROUND(100.0 * COUNT(*) FILTER (WHERE hoan_thanh >= moc_3 AND ty_le_nhan >= 0.8) / COUNT(*)) AS pct_moc_3
FROM buoi_sang b
JOIN driver_change c ON c.driver_id = b.driver_id
JOIN moc m ON m.nhom = c.nhom
GROUP BY m.nhom
ORDER BY m.nhom;
