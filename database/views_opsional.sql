-- VIEW OPSIONAL (TIDAK WAJIB). Aplikasi tidak membutuhkannya.
-- Boleh diimpor di XAMPP untuk melihat laporan lewat phpMyAdmin.
-- JANGAN diimpor di InfinityFree: CREATE VIEW ditolak oleh hosting.
SET NAMES utf8mb4;
-- =====================================================================
-- BAGIAN 3 : VIEW UNTUK LAPORAN & DASBOR MANAJER
-- =====================================================================

-- Umur barang dan penanda melewati umur pakai
CREATE VIEW v_barang_umur AS
SELECT b.id_barang, b.kode_inventaris, b.nama_barang, k.nama_kategori,
       b.tanggal_perolehan, b.kondisi,
       TIMESTAMPDIFF(YEAR, b.tanggal_perolehan, CURDATE()) AS umur_tahun,
       k.umur_pakai_tahun,
       CASE
         WHEN TIMESTAMPDIFF(YEAR, b.tanggal_perolehan, CURDATE()) >= k.umur_pakai_tahun THEN 'Lewat umur pakai'
         WHEN TIMESTAMPDIFF(YEAR, b.tanggal_perolehan, CURDATE()) >= k.umur_pakai_tahun - 1 THEN 'Mendekati umur pakai'
         ELSE 'Layak'
       END AS status_umur
FROM barang b
JOIN kategori k ON k.id_kategori = b.id_kategori
WHERE b.tanggal_perolehan IS NOT NULL
  AND k.nama_kategori <> 'Persediaan Tanpa Kode';

-- Peminjaman yang belum kembali + status terlambat dihitung otomatis
CREATE VIEW v_peminjaman_aktif AS
SELECT p.id_peminjaman, pj.nama AS peminjam, pj.instansi, pj.no_hp,
       p.tanggal_pinjam, p.tanggal_jatuh_tempo, p.total_biaya,
       CASE WHEN p.tanggal_jatuh_tempo < CURDATE() THEN 'terlambat' ELSE 'dipinjam' END AS status_terkini,
       GREATEST(DATEDIFF(CURDATE(), p.tanggal_jatuh_tempo), 0) AS hari_terlambat
FROM peminjaman p
JOIN peminjam pj ON pj.id_peminjam = p.id_peminjam
WHERE p.tanggal_kembali IS NULL;

-- Rekap jumlah barang per kategori dan kondisi
CREATE VIEW v_rekap_kategori AS
SELECT k.nama_kategori,
       COUNT(b.id_barang)                                         AS jenis_barang,
       COALESCE(SUM(b.jumlah_total), 0)                           AS total_unit,
       COALESCE(SUM(b.jumlah_tersedia), 0)                        AS unit_tersedia,
       COALESCE(SUM(CASE WHEN b.kondisi = 'baik'   THEN 1 ELSE 0 END), 0) AS jenis_baik,
       COALESCE(SUM(CASE WHEN b.kondisi = 'rusak'  THEN 1 ELSE 0 END), 0) AS jenis_rusak,
       COALESCE(SUM(CASE WHEN b.kondisi = 'hilang' THEN 1 ELSE 0 END), 0) AS jenis_hilang
FROM kategori k
LEFT JOIN barang b ON b.id_kategori = k.id_kategori
GROUP BY k.id_kategori, k.nama_kategori;

-- Pendapatan sewa per bulan
CREATE VIEW v_pendapatan_bulanan AS
SELECT DATE_FORMAT(tanggal_pinjam, '%Y-%m') AS bulan,
       COUNT(*)          AS jumlah_peminjaman,
       SUM(total_biaya)  AS total_pendapatan
FROM peminjaman
GROUP BY DATE_FORMAT(tanggal_pinjam, '%Y-%m');

-- Selisih jumlah fisik vs seharusnya ada di PKM (total - sedang dipinjam)
-- pada pemeriksaan terakhir tiap barang; selisih negatif = barang kurang
CREATE VIEW v_selisih_pemeriksaan AS
SELECT b.kode_inventaris, b.nama_barang, pm.tanggal_periksa, pm.jenis,
       b.jumlah_total - COALESCE(pinjam.jumlah_dipinjam, 0) AS seharusnya_ada,
       dp.jumlah_ditemukan,
       dp.jumlah_ditemukan - (b.jumlah_total - COALESCE(pinjam.jumlah_dipinjam, 0)) AS selisih,
       dp.kondisi, dp.tindakan
FROM detail_pemeriksaan dp
JOIN pemeriksaan pm ON pm.id_pemeriksaan = dp.id_pemeriksaan
JOIN barang b       ON b.id_barang       = dp.id_barang
LEFT JOIN (
  SELECT d.id_barang, SUM(d.jumlah) AS jumlah_dipinjam
  FROM detail_peminjaman d
  JOIN peminjaman p ON p.id_peminjaman = d.id_peminjaman
  WHERE p.tanggal_kembali IS NULL
  GROUP BY d.id_barang
) pinjam ON pinjam.id_barang = b.id_barang
WHERE pm.tanggal_periksa = (
  SELECT MAX(pm2.tanggal_periksa)
  FROM detail_pemeriksaan dp2
  JOIN pemeriksaan pm2 ON pm2.id_pemeriksaan = dp2.id_pemeriksaan
  WHERE dp2.id_barang = dp.id_barang
);
