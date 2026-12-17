-- =====================================================================
-- Proyek: Analisis Penjualan Coffee Shop (Jan-Jun 2023)
-- Tabel  : coffee_sales
-- Kolom  : transaction_id, transaction_date, transaction_time,
--          transaction_qty, store_id, store_location, product_id,
--          unit_price, product_category, product_type, product_detail
-- Catatan: ditulis untuk PostgreSQL/MySQL. Jika memakai SQLite,
--          ganti EXTRACT(...) dengan strftime(...).
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. IMPOR DATA
-- Simpan sheet "Transactions" sebagai CSV, lalu impor ke tabel
-- coffee_sales (DBeaver / pgAdmin / MySQL Workbench punya fitur Import).
-- ---------------------------------------------------------------------


-- ---------------------------------------------------------------------
-- 1. VALIDASI DATA
-- ---------------------------------------------------------------------

-- 1a. Ukuran data dan rentang tanggal
SELECT COUNT(*)                  AS total_baris,
       COUNT(DISTINCT store_id)  AS jumlah_toko,
       COUNT(DISTINCT product_id) AS jumlah_produk,
       MIN(transaction_date)     AS tanggal_awal,
       MAX(transaction_date)     AS tanggal_akhir
FROM coffee_sales;

-- 1b. Nilai kosong pada kolom penting
SELECT SUM(CASE WHEN transaction_date IS NULL THEN 1 ELSE 0 END) AS null_tanggal,
       SUM(CASE WHEN transaction_qty  IS NULL THEN 1 ELSE 0 END) AS null_qty,
       SUM(CASE WHEN unit_price       IS NULL THEN 1 ELSE 0 END) AS null_harga,
       SUM(CASE WHEN product_id       IS NULL THEN 1 ELSE 0 END) AS null_produk
FROM coffee_sales;

-- 1c. ID transaksi ganda (hasil yang diharapkan: 0 baris)
SELECT transaction_id, COUNT(*) AS jumlah
FROM coffee_sales
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- 1d. Produk yang punya lebih dari satu harga
SELECT product_id, product_detail,
       COUNT(DISTINCT unit_price) AS jumlah_harga,
       MIN(unit_price)            AS harga_min,
       MAX(unit_price)            AS harga_max
FROM coffee_sales
GROUP BY product_id, product_detail
HAVING COUNT(DISTINCT unit_price) > 1
ORDER BY jumlah_harga DESC;

-- 1e. Kapan perubahan harga terjadi? (ganti 32 dengan product_id dari 1d)
SELECT unit_price,
       MIN(transaction_date) AS pertama_dipakai,
       MAX(transaction_date) AS terakhir_dipakai,
       COUNT(*)              AS jumlah_baris
FROM coffee_sales
WHERE product_id = 32
GROUP BY unit_price
ORDER BY pertama_dipakai;


-- ---------------------------------------------------------------------
-- 2. VIEW DASAR (menambah kolom revenue, bulan, nama bulan, dan jam)
-- ---------------------------------------------------------------------
-- Catatan: transaction_date tersimpan sebagai teks (format bulan/hari/tahun),
-- jadi harus dikonversi dulu ke tipe tanggal agar bulan tidak bernilai NULL.
CREATE OR REPLACE VIEW sales_clean AS
SELECT t.*,
       CASE t.bulan
            WHEN 1 THEN 'Januari'   WHEN 2 THEN 'Februari'
            WHEN 3 THEN 'Maret'     WHEN 4 THEN 'April'
            WHEN 5 THEN 'Mei'       WHEN 6 THEN 'Juni'
            WHEN 7 THEN 'Juli'      WHEN 8 THEN 'Agustus'
            WHEN 9 THEN 'September' WHEN 10 THEN 'Oktober'
            WHEN 11 THEN 'November' WHEN 12 THEN 'Desember'
       END AS nama_bulan
FROM (
    SELECT transaction_id,
           transaction_date,
           transaction_time,
           MONTH(STR_TO_DATE(transaction_date, '%m/%d/%Y')) AS bulan,   -- MySQL
        -- EXTRACT(MONTH FROM TO_DATE(transaction_date, 'MM/DD/YYYY')) AS bulan,  -- PostgreSQL
           EXTRACT(HOUR FROM transaction_time) AS jam,
           store_location,
           product_category,
           product_type,
           product_detail,
           transaction_qty,
           unit_price,
           transaction_qty * unit_price AS revenue
    FROM coffee_sales
) t;


-- ---------------------------------------------------------------------
-- 3. PERTANYAAN 1: Bagaimana tren revenue bulanan, dan apa pendorongnya?
-- ---------------------------------------------------------------------
WITH bulanan AS (
    SELECT bulan,
           SUM(revenue)              AS revenue,
           COUNT(transaction_id)     AS jumlah_transaksi,
           SUM(revenue) / COUNT(transaction_id) AS rata2_per_transaksi
    FROM sales_clean
    GROUP BY bulan
)
SELECT bulan,
       revenue,
       jumlah_transaksi,
       ROUND(rata2_per_transaksi, 2) AS rata2_per_transaksi,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY bulan))
             / LAG(revenue) OVER (ORDER BY bulan), 1) AS pertumbuhan_mom_persen
FROM bulanan
ORDER BY bulan;


-- ---------------------------------------------------------------------
-- 4. PERTANYAAN 2: Kategori dan produk mana yang menyumbang paling besar?
-- ---------------------------------------------------------------------

-- 4a. Kontribusi per kategori
SELECT product_category,
       SUM(revenue) AS revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS persen_total
FROM sales_clean
GROUP BY product_category
ORDER BY revenue DESC;

-- 4b. Top 10 produk + kontribusi kumulatif (analisis Pareto)
WITH per_produk AS (
    SELECT product_detail,
           SUM(revenue) AS revenue
    FROM sales_clean
    GROUP BY product_detail
)
SELECT product_detail,
       revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS persen_total,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC)
             / SUM(revenue) OVER (), 1) AS persen_kumulatif
FROM per_produk
ORDER BY revenue DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 5. PERTANYAAN 3: Kapan jam tersibuk, dan di mana jam sepinya?
-- ---------------------------------------------------------------------
SELECT jam,
       COUNT(transaction_id) AS jumlah_transaksi,
       SUM(revenue)          AS revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS persen_total
FROM sales_clean
GROUP BY jam
ORDER BY jam;


-- ---------------------------------------------------------------------
-- 6. PERTANYAAN 4: Apakah product mix berbeda antar toko?
-- ---------------------------------------------------------------------

-- 6a. Revenue per toko
SELECT store_location,
       SUM(revenue)          AS revenue,
       COUNT(transaction_id) AS jumlah_transaksi
FROM sales_clean
GROUP BY store_location
ORDER BY revenue DESC;

-- 6b. Porsi tiap kategori di masing-masing toko (persen dari revenue toko)
SELECT store_location,
       product_category,
       SUM(revenue) AS revenue,
       ROUND(100.0 * SUM(revenue)
             / SUM(SUM(revenue)) OVER (PARTITION BY store_location), 1) AS persen_di_toko
FROM sales_clean
GROUP BY store_location, product_category
ORDER BY store_location, revenue DESC;
