"""Sinh dữ liệu GIẢ LẬP cho dự án (không dùng dữ liệu công ty thật).
Chạy: python tao_du_lieu.py  -> tạo drivers.csv, orders.csv, bonus_payments.csv
"""
import csv, os
from datetime import date, datetime, timedelta
import numpy as np

rng = np.random.default_rng(2026)
OUT = os.path.dirname(os.path.abspath(__file__))
START, PROGRAM, DAYS = date(2026, 9, 7), date(2026, 10, 5), 56
CITIES = {"Đà Nẵng": 1, "Cần Thơ": 1, "Hải Phòng": 0, "Biên Hòa": 0}  # 1 = có thưởng
VARIANTS = {"Đà Nẵng": ["Da Nang", "ĐN", "đà nẵng "], "Cần Thơ": ["Can Tho", "CT", "cần thơ "],
            "Hải Phòng": ["Hai Phong", "HP", "hải phòng "], "Biên Hòa": ["Bien Hoa", "BH", "biên hòa "]}
# p online, số đơn mời 9-12h, số đơn mời giờ khác, tỷ lệ nhận
BASE = {"L": (.45, 2.2, 3.5, .74), "M": (.65, 3.8, 5.5, .82), "H": (.85, 5.6, 8.5, .91)}
# tác động giả định của thưởng
EFFECT = {"L": (.09, 1.12, .97, .04), "M": (.08, 1.20, .96, .06), "H": (.00, 1.02, 1.0, .01)}
SEASON = 1.08  # mùa cao điểm: tăng ở MỌI thành phố, kể cả nơi không thưởng

drivers, orders, bonus = [], [], []
did = oid = 0
for city, treated in CITIES.items():
    for _ in range(60):
        did += 1
        d = f"TX{did:03d}"
        t = rng.choice(["L", "M", "H"], p=[.35, .40, .25])
        drivers.append([d, city, START - timedelta(days=int(rng.integers(40, 900)))])
        k = rng.normal(1, .10)
        for i in range(DAYS):
            day = START + timedelta(days=i)
            p, w, o, a = BASE[t]
            post = day >= PROGRAM
            if post:
                w, o = w * SEASON, o * SEASON
                if treated:
                    e = EFFECT[t]
                    p, w, o, a = p + e[0], w * e[1], o * e[2], a + e[3]
            if rng.random() > p:
                continue
            offers = [(9, 12)] * rng.poisson(w * k) + [None] * rng.poisson(o * k)
            done = taken = n = 0
            for slot in offers:
                if slot:
                    h = int(rng.integers(9, 12)); n += 1
                else:
                    h = int(rng.choice([7, 8, 12, 13, 14, 15, 16, 17, 18, 19, 20]))
                ts = datetime(day.year, day.month, day.day, h, int(rng.integers(60)), int(rng.integers(60)))
                s = "rejected" if rng.random() > a else ("completed" if rng.random() < .94 else "cancelled")
                if slot:
                    taken += s != "rejected"; done += s == "completed"
                fee = int(rng.integers(18, 36)) * 1000 if s == "completed" else None
                c = city
                if day < date(2026, 9, 21) and rng.random() < .30:
                    c = VARIANTS[city][int(rng.integers(3))]
                if day == date(2026, 9, 24):
                    fee = None
                orders.append([d, c, ts, s, fee])
            if post and treated:
                ok = done >= 4 and taken / n >= .80
                # lỗi cấu hình: Cần Thơ 19-25/10 quên kiểm tra điều kiện tỷ lệ nhận đơn
                bug = city == "Cần Thơ" and date(2026, 10, 19) <= day <= date(2026, 10, 25) and done >= 4
                if ok or bug:
                    bonus.append([d, day, 25000])
                    if city == "Đà Nẵng" and day == date(2026, 10, 14):  # lỗi chạy chi trả 2 lần
                        bonus.append([d, day, 25000])
orders.sort(key=lambda r: r[2])
rows = []
for r in orders:
    oid += 1
    row = [f"DH{oid:06d}"] + r
    rows.append(row)
    if date(2026, 9, 16) <= r[2].date() <= date(2026, 9, 18) and rng.random() < .12:
        rows.append(row)  # hệ thống ghi lặp dòng
bonus.sort(key=lambda r: (r[1], r[0]))

def save(name, head, data):
    with open(os.path.join(OUT, name), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f); w.writerow(head); w.writerows(data)
    print(name, len(data))
save("drivers.csv", ["driver_id", "city", "join_date"], drivers)
save("orders.csv", ["order_id", "driver_id", "city", "created_at", "status", "fee"], rows)
save("bonus_payments.csv", ["payment_id", "driver_id", "work_date", "amount"],
     [[f"TT{i+1:05d}"] + b for i, b in enumerate(bonus)])
