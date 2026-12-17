# Coffee Shop Sales Analysis (Januari–Juni 2023)

Analisis 149.116 transaksi dari tiga toko kopi di New York untuk memahami tren penjualan, produk dan jam tersibuk, serta peluang menaikkan revenue. Dikerjakan dengan **MySQL** (validasi dan analisis) dan **Excel** (dashboard interaktif dengan PivotTable, PivotChart, dan slicer).

![dashboard](dashboard.png.png.png)

## Pertanyaan bisnis

1. Bagaimana tren revenue bulanan, dan apa pendorongnya?
2. Kategori dan produk mana yang menyumbang paling besar?
3. Kapan jam tersibuk?
4. Apakah komposisi produk berbeda antar toko?

## Data

- **Sumber:** [https://app.mavenanalytics.io/datasets?search=Coffee+Shop+Sales ]
- 149.116 baris transaksi, 1 Januari–30 Juni 2023, tiga toko (Astoria, Hell's Kitchen, Lower Manhattan), 80 produk dalam 9 kategori.
- Tidak tersedia: data biaya/profit, ID pelanggan, dan ID keranjang belanja.
- Dataset tidak diunggah ke repositori ini; silakan unduh dari sumber aslinya.

## Temuan utama

- **Pertumbuhan didorong volume, bukan nilai belanja.** Revenue naik sekitar 104% (Januari $81.678 menjadi Juni $166.486). Jumlah transaksi naik dari 17.314 menjadi 35.352, sedangkan rata-rata per transaksi stabil di sekitar $4,7.
- **Coffee dan Tea menyumbang sekitar 67% revenue** (Coffee 38,6%, Tea 28,1%).
- **Jam 08.00–10.00 menyumbang sekitar 37% revenue**, dengan puncak pukul 10.00.
- Enam dari sepuluh produk teratas berukuran Large (Lg).
- Revenue antar toko hampir merata.

## Contoh query: tren bulanan dan pertumbuhan MoM

```sql
WITH bulanan AS (
    SELECT bulan, nama_bulan,
           SUM(revenue)          AS revenue,
           COUNT(transaction_id) AS jumlah_transaksi
    FROM sales_clean
    GROUP BY bulan, nama_bulan
)
SELECT nama_bulan, revenue, jumlah_transaksi,
       ROUND(revenue / jumlah_transaksi, 2) AS rata2_per_transaksi,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY bulan))
             / LAG(revenue) OVER (ORDER BY bulan), 1) AS pertumbuhan_mom_persen
FROM bulanan
ORDER BY bulan;
```

| Bulan | Revenue | Transaksi | Rata-rata per transaksi | Pertumbuhan MoM |
|---|---|---|---|---|
| Januari | $81.678 | 17.314 | $4,72 | - |
| Februari | $76.145 | 16.359 | $4,65 | -6,8% |
| Maret | $98.835 | 21.229 | $4,66 | +29,8% |
| April | $118.941 | 25.335 | $4,69 | +20,3% |
| Mei | $156.728 | 33.527 | $4,67 | +31,8% |
| Juni | $166.486 | 35.352 | $4,71 | +6,2% |

Insight: transaksi tumbuh dua kali lipat sementara nilai per transaksi hampir tidak berubah, jadi pertumbuhan berasal dari lebih banyak pelanggan, bukan dari belanja yang lebih besar.

Query lengkap (validasi data, pembersihan, kontribusi kategori, analisis jam, dan perbandingan toko) ada di [`coffee_shop_analysis.sql`](coffee_shop_analysis.sql).

## Validasi

Angka di dashboard dicocokkan dengan hasil query SQL: total revenue $698.812,33, 149.116 transaksi, dan 214.470 item terjual.

## Keterbatasan

- Data hanya enam bulan, jadi kenaikan revenue belum tentu tren jangka panjang (bisa juga pola musiman).
- Tanpa data biaya, dampak terhadap profit belum bisa dipastikan.
- Tanpa ID pelanggan atau keranjang, analisis retensi dan kombinasi produk tidak dapat dilakukan.

## Studi kasus lengkap

[https://drive.google.com/drive/folders/1jCcQhC0rHF0RPqPBMo_6y1vniZqSVa0T?usp=drive_link]

## Kontak

[Safia Zulkarnain] | [www.linkedin.com/in/safia-zulkarnain-b5b473221] | [zulkarnainsafia@gmail.com]
