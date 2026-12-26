# Thưởng tài xế có thật sự hiệu quả không?

> English summary: SQL analysis of a driver bonus program at a fictional delivery company, using synthetic data. A simple before/after comparison shows +30% morning orders, but part of that is seasonal. Against control cities, the program added about 0.58 completed orders per driver per day. 47% of the budget went to already highly active drivers, who showed no measurable increase.

## Bài toán

Một công ty giao hàng hư cấu thiếu tài xế trong khung 9–12h. Từ 05/10/2026, công ty thưởng 25.000đ/ngày cho tài xế ở Đà Nẵng và Cần Thơ nếu trong khung giờ này:

- Hoàn thành từ 4 đơn trở lên, và
- Nhận ít nhất 80% số đơn được mời.

Hải Phòng và Biên Hòa không có thưởng, dùng làm nhóm đối chứng. Câu hỏi của quản lý: có nên tiếp tục chương trình, và nên sửa gì?

## Kết quả

![Tác động và tiền thưởng theo nhóm tài xế](images/tac_dong_theo_nhom.png)

1. So trước/sau thì phóng đại hiệu quả. Đơn 9–12h ở nơi có thưởng tăng 30,1%, nhưng nơi không thưởng cũng tăng 8,0% do mùa cao điểm.
2. Chương trình có tác động thật. Sau khi trừ nhóm đối chứng, mỗi tài xế hoàn thành thêm 0,44 đơn/ngày trong 9–12h và 0,58 đơn/ngày tính cả ngày (khoảng tin cậy 95%: 0,25–0,90). Chưa thấy dấu hiệu đơn chỉ dịch từ giờ khác sang.
3. Tiền chưa đi đúng chỗ. Nhóm hoạt động trung bình tăng nhiều nhất (+1,20 đơn/ngày). Nhóm hoạt động cao nhận 47,0% tiền thưởng nhưng chưa thấy tăng (−0,36; khoảng tin cậy từ −1,13 đến 0,41).
4. Chi phí: khoảng 14.000đ cho mỗi đơn tăng thêm, trong khi phí trung bình là 26.449đ/đơn. Đây là phí thu, không phải lợi nhuận, nên chưa kết luận được là có lãi.
5. Có 24 khoản chi sai, tổng 600.000đ: 15 khoản trả trùng ở Đà Nẵng ngày 14/10 và 9 khoản không đủ điều kiện ở Cần Thơ trong tuần 19–25/10.
6. Đà Nẵng và Cần Thơ đều có tác động (+0,70 và +0,46 đơn/ngày). Chưa đủ cơ sở nói Đà Nẵng hiệu quả hơn, vì khoảng tin cậy của chênh lệch là −0,22 đến 0,70.

## Đề xuất

1. Đổi mốc thưởng theo nhóm, giữ khung 9–12h. Trước chương trình, mỗi nhóm đạt mốc 1 ở khoảng 1/3 số buổi sáng, nên độ khó tương đương. Mức tiền từng mốc cần tính theo ngân sách.
2. Thử ở một thành phố trong 4 tuần, giữ một thành phố đối chứng. Theo dõi đơn
   hoàn thành/tài xế/ngày, chi phí mỗi đơn tăng thêm và số tài xế nhóm Cao nghỉ chạy.
3. Kiểm tra trước khi chi. Nhận đơn từ 80%; hủy đơn do tài xế dưới 20% theo tuần
   (cần bổ sung dữ liệu ai là người hủy); mỗi mốc chỉ chi một lần mỗi ngày. Lý do: đã
   có 24 khoản chi sai, tổng 600.000đ.

Bảng mốc thưởng đề xuất (khung 9–12h):

| Nhóm | Mốc 1 | Mốc 2 | Mốc 3 |
|---|---|---|---|
| Thấp | 2 đơn | 3 đơn | 5 đơn |
| Trung bình | 4 đơn | 6 đơn | 8 đơn |
| Cao | 6 đơn | 8 đơn | 10 đơn |

## Dữ liệu

| Bảng | Số dòng | Nội dung |
|---|---|---|
| `drivers` | 240 | Tài xế, thành phố, ngày tham gia |
| `orders_raw` | 93.496 | Mỗi dòng là một đơn được mời: completed / cancelled / rejected |
| `bonus_payments` | 1.090 | Các khoản thưởng đã chi |

Thời gian: 07/09–01/11/2026, 28 ngày trước và 28 ngày trong chương trình.

### Lỗi dữ liệu và cách xử lý

| Lỗi | Xử lý |
|---|---|
| 567 dòng trùng, ngày 16–18/09 | Bỏ dòng trùng hoàn toàn, còn 92.929 đơn |
| Tên thành phố viết 4 kiểu, trước 21/09 | Lấy thành phố từ bảng `drivers` |
| 1.208 đơn hoàn thành thiếu phí, ngày 24/09 | Để trống, không tự điền; chỉ ảnh hưởng phí trung bình |

## Phương pháp

- Difference-in-differences: tác động = thay đổi ở nơi có thưởng trừ thay đổi ở nơi không thưởng.
- Nhóm tài xế: xếp theo số đơn/ngày *trước* chương trình: dưới 3 (thấp), 3 đến dưới 7 (trung bình), từ 7 (cao).

## Hạn chế

- Chỉ có 4 thành phố. Nếu có sự kiện riêng ở một thành phố, kết quả sẽ bị lệch, và khoảng tin cậy ở trên chưa tính đến điều này.
- Chưa có dữ liệu lợi nhuận mỗi đơn.
- Dữ liệu giả lập nên các con số minh họa cách phân tích, không phản ánh thị trường thật.

## Chạy lại

1. Chạy `sql/01_tao_bang.sql` trên PostgreSQL.
2. Import `drivers.csv` → `drivers`, `orders.csv` → `orders_raw`, `bonus_payments.csv` → `bonus_payments`.
3. Chạy `sql/02_lam_sach.sql`, rồi `sql/03_phan_tich.sql`.

*AI hỗ trợ tạo dữ liệu giả lập, viết SQL và góp ý phần diễn giải.*
