-- DATA INVENTARIS HIMA ILKOM 2026 - SUMBER PDF RESMI HIMA
-- 60 entri inventaris utama + 44 persediaan tanpa kode.
-- Script ini untuk DATABASE BARU / RESET: DROPs seluruh tabel dan DATA LAMA akan hilang.
-- Lakukan BACKUP database dari phpMyAdmin sebelum menjalankannya.
-- Data anggota, peminjam, transaksi, pengajuan, harga sewa, lokasi dan tanggal tepat
-- TIDAK DISAJIKAN dalam dokumen resmi; tidak dibuat-buat.
-- Akun demo HANYA untuk akses demonstrasi, bukan identitas pengurus asli.
-- Kategori, umur pakai sementara (3 tahun), dan kode akhiran/HP bukan berasal dari HIMA.
-- Tanggal perolehan NULL karena dokumen hanya menyatakan bulan/tahun di kode.
-- DB jumlah_total=0 pada Shuttlekok hanya placeholder sementara; sumber kosong.
-- DB kondisi baik untuk baris tanpa status hanyalah placeholder karena kolom NOT NULL.
-- DB biaya_sewa=0 hanya placeholder, bukan berarti gratis.

-- =====================================================================
--  DATABASE SISTEM INFORMASI INVENTARIS HIMA ILMU KOMPUTER UNNES
--  Kelompok 5 - Sistem Informasi Manajemen 2026
--  DBMS : MySQL / MariaDB (XAMPP)
--  Cara pakai: buat database `inventaris_hima` di phpMyAdmin,
--              pilih database itu, lalu Import file ini.
--  Akun demo (password semua: hima2026):
--      psdo_demo  -> Biro PSDO (kelola data)
--      bph_demo   -> BPH (lihat laporan)
--      ketua_demo -> Ketua HIMA (lihat dasbor)
--  Halaman publik (tanpa login): katalog.php, ajukan.php, status.php
-- =====================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP VIEW  IF EXISTS v_barang_umur;
DROP VIEW  IF EXISTS v_peminjaman_aktif;
DROP VIEW  IF EXISTS v_rekap_kategori;
DROP VIEW  IF EXISTS v_pendapatan_bulanan;
DROP VIEW  IF EXISTS v_selisih_pemeriksaan;

DROP TABLE IF EXISTS detail_pengajuan;
DROP TABLE IF EXISTS pengajuan;
DROP TABLE IF EXISTS detail_pemeriksaan;
DROP TABLE IF EXISTS pemeriksaan;
DROP TABLE IF EXISTS detail_peminjaman;
DROP TABLE IF EXISTS peminjaman;
DROP TABLE IF EXISTS peminjam;
DROP TABLE IF EXISTS transaksi_barang;
DROP TABLE IF EXISTS arsip_inventaris;
DROP TABLE IF EXISTS barang;
DROP TABLE IF EXISTS kategori;
DROP TABLE IF EXISTS pengguna;
DROP TABLE IF EXISTS periode_kepengurusan;

SET FOREIGN_KEY_CHECKS = 1;

-- =====================================================================
-- BAGIAN 1 : STRUKTUR TABEL (urut sesuai dependensi foreign key)
-- =====================================================================

-- 1. periode_kepengurusan --------------------------------------------
CREATE TABLE periode_kepengurusan (
  id_periode      INT AUTO_INCREMENT PRIMARY KEY,
  nama_periode    VARCHAR(50)  NOT NULL,
  tanggal_mulai   DATE         NOT NULL,
  tanggal_selesai DATE         NOT NULL,
  status_aktif    BOOLEAN      NOT NULL DEFAULT FALSE,
  CONSTRAINT chk_periode_tanggal CHECK (tanggal_selesai > tanggal_mulai)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. kategori ----------------------------------------------------------
CREATE TABLE kategori (
  id_kategori      INT AUTO_INCREMENT PRIMARY KEY,
  nama_kategori    VARCHAR(50) NOT NULL UNIQUE,
  umur_pakai_tahun INT         NOT NULL DEFAULT 3,
  CONSTRAINT chk_umur_pakai CHECK (umur_pakai_tahun > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. peminjam ----------------------------------------------------------
CREATE TABLE peminjam (
  id_peminjam INT AUTO_INCREMENT PRIMARY KEY,
  nama        VARCHAR(100) NOT NULL,
  instansi    VARCHAR(100) NOT NULL,
  no_hp       VARCHAR(20)  NOT NULL,
  email       VARCHAR(100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. pengguna ----------------------------------------------------------
CREATE TABLE pengguna (
  id_pengguna   INT AUTO_INCREMENT PRIMARY KEY,
  id_periode    INT          NOT NULL,
  nama          VARCHAR(100) NOT NULL,
  username      VARCHAR(50)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  peran         ENUM('psdo','bph','ketua') NOT NULL,
  CONSTRAINT fk_pengguna_periode FOREIGN KEY (id_periode)
    REFERENCES periode_kepengurusan(id_periode)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. barang ------------------------------------------------------------
CREATE TABLE barang (
  id_barang         INT AUTO_INCREMENT PRIMARY KEY,
  id_kategori       INT           NOT NULL,
  kode_inventaris   VARCHAR(20)   NOT NULL UNIQUE,   -- format 001.02.2024
  nama_barang       VARCHAR(100)  NOT NULL,
  satuan            VARCHAR(20)   NOT NULL,
  jumlah_total      INT           NOT NULL DEFAULT 0,
  jumlah_tersedia   INT           NOT NULL DEFAULT 0,
  lokasi            VARCHAR(50)   NOT NULL DEFAULT 'PKM',
  tanggal_perolehan DATE,
  kondisi           ENUM('baik','rusak','hilang') NOT NULL DEFAULT 'baik',
  biaya_sewa        DECIMAL(10,2) NOT NULL DEFAULT 0,
  keterangan        TEXT,
  CONSTRAINT chk_jumlah_total    CHECK (jumlah_total >= 0),
  CONSTRAINT chk_jumlah_tersedia CHECK (jumlah_tersedia >= 0 AND jumlah_tersedia <= jumlah_total),
  CONSTRAINT chk_biaya_sewa      CHECK (biaya_sewa >= 0),
  CONSTRAINT fk_barang_kategori FOREIGN KEY (id_kategori)
    REFERENCES kategori(id_kategori)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 6. transaksi_barang --------------------------------------------------
CREATE TABLE transaksi_barang (
  id_transaksi INT AUTO_INCREMENT PRIMARY KEY,
  id_barang    INT  NOT NULL,
  id_pengguna  INT  NOT NULL,
  jenis        ENUM('masuk','keluar') NOT NULL,
  jumlah       INT  NOT NULL,
  tanggal      DATE NOT NULL,
  keterangan   TEXT,
  CONSTRAINT chk_transaksi_jumlah CHECK (jumlah > 0),
  CONSTRAINT fk_transaksi_barang FOREIGN KEY (id_barang)
    REFERENCES barang(id_barang) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transaksi_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 7. peminjaman --------------------------------------------------------
CREATE TABLE peminjaman (
  id_peminjaman       INT AUTO_INCREMENT PRIMARY KEY,
  id_peminjam         INT  NOT NULL,
  id_pengguna         INT  NOT NULL,
  tanggal_pinjam      DATE NOT NULL,
  tanggal_jatuh_tempo DATE NOT NULL,
  tanggal_kembali     DATE NULL,
  status              ENUM('dipinjam','kembali','terlambat') NOT NULL DEFAULT 'dipinjam',
  total_biaya         DECIMAL(10,2) NOT NULL DEFAULT 0,
  CONSTRAINT chk_jatuh_tempo CHECK (tanggal_jatuh_tempo >= tanggal_pinjam),
  CONSTRAINT fk_peminjaman_peminjam FOREIGN KEY (id_peminjam)
    REFERENCES peminjam(id_peminjam) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_peminjaman_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 8. detail_peminjaman -------------------------------------------------
CREATE TABLE detail_peminjaman (
  id_detail       INT AUTO_INCREMENT PRIMARY KEY,
  id_peminjaman   INT NOT NULL,
  id_barang       INT NOT NULL,
  jumlah          INT NOT NULL,
  kondisi_keluar  ENUM('baik','rusak','hilang') NOT NULL DEFAULT 'baik',
  kondisi_kembali ENUM('baik','rusak','hilang') NULL,
  subtotal_biaya  DECIMAL(10,2) NOT NULL DEFAULT 0,
  CONSTRAINT chk_detail_jumlah CHECK (jumlah > 0),
  CONSTRAINT fk_detail_peminjaman FOREIGN KEY (id_peminjaman)
    REFERENCES peminjaman(id_peminjaman) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_detail_barang FOREIGN KEY (id_barang)
    REFERENCES barang(id_barang) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 9. pemeriksaan -------------------------------------------------------
CREATE TABLE pemeriksaan (
  id_pemeriksaan  INT AUTO_INCREMENT PRIMARY KEY,
  id_pengguna     INT  NOT NULL,
  tanggal_periksa DATE NOT NULL,
  jenis           ENUM('pkm_service','insidental') NOT NULL,
  catatan         TEXT,
  CONSTRAINT fk_pemeriksaan_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 10. detail_pemeriksaan -----------------------------------------------
CREATE TABLE detail_pemeriksaan (
  id_detail_periksa INT AUTO_INCREMENT PRIMARY KEY,
  id_pemeriksaan    INT NOT NULL,
  id_barang         INT NOT NULL,
  kondisi           ENUM('baik','rusak','hilang') NOT NULL,
  jumlah_ditemukan  INT NOT NULL,
  tindakan          TEXT,
  CONSTRAINT chk_jumlah_ditemukan CHECK (jumlah_ditemukan >= 0),
  CONSTRAINT fk_dperiksa_pemeriksaan FOREIGN KEY (id_pemeriksaan)
    REFERENCES pemeriksaan(id_pemeriksaan) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dperiksa_barang FOREIGN KEY (id_barang)
    REFERENCES barang(id_barang) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 11. arsip_inventaris -------------------------------------------------
CREATE TABLE arsip_inventaris (
  id_arsip      INT AUTO_INCREMENT PRIMARY KEY,
  id_periode    INT  NOT NULL,
  id_barang     INT  NOT NULL,
  jumlah        INT  NOT NULL,
  kondisi       ENUM('baik','rusak','hilang') NOT NULL,
  tanggal_arsip DATE NOT NULL,
  CONSTRAINT uq_arsip_periode_barang UNIQUE (id_periode, id_barang),
  CONSTRAINT fk_arsip_periode FOREIGN KEY (id_periode)
    REFERENCES periode_kepengurusan(id_periode) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_arsip_barang FOREIGN KEY (id_barang)
    REFERENCES barang(id_barang) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 12. pengajuan ---------------------------------------------------------
-- permohonan peminjaman yang diisi sendiri oleh peminjam lewat halaman publik
CREATE TABLE pengajuan (
  id_pengajuan            INT AUTO_INCREMENT PRIMARY KEY,
  kode_pengajuan          VARCHAR(12)  NOT NULL UNIQUE,        -- contoh: AJ-7K3M9Q
  nama                    VARCHAR(100) NOT NULL,
  instansi                VARCHAR(100) NOT NULL,
  no_hp                   VARCHAR(20)  NOT NULL,
  email                   VARCHAR(100),
  tanggal_pinjam          DATE         NOT NULL,
  tanggal_kembali_rencana DATE         NOT NULL,
  keperluan               TEXT         NOT NULL,
  status                  ENUM('menunggu','disetujui','ditolak') NOT NULL DEFAULT 'menunggu',
  catatan_psdo            TEXT,
  id_pengguna             INT NULL,     -- petugas PSDO yang memproses
  id_peminjaman           INT NULL,     -- terisi jika disetujui dan menjadi peminjaman
  dibuat_pada             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diproses_pada           DATETIME     NULL,
  CONSTRAINT chk_pengajuan_tanggal CHECK (tanggal_kembali_rencana >= tanggal_pinjam),
  CONSTRAINT fk_pengajuan_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_pengajuan_peminjaman FOREIGN KEY (id_peminjaman)
    REFERENCES peminjaman(id_peminjaman) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 13. detail_pengajuan --------------------------------------------------
CREATE TABLE detail_pengajuan (
  id_detail_pengajuan INT AUTO_INCREMENT PRIMARY KEY,
  id_pengajuan        INT NOT NULL,
  id_barang           INT NOT NULL,
  jumlah              INT NOT NULL,
  CONSTRAINT chk_dpengajuan_jumlah CHECK (jumlah > 0),
  CONSTRAINT fk_dpengajuan_pengajuan FOREIGN KEY (id_pengajuan)
    REFERENCES pengajuan(id_pengajuan) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dpengajuan_barang FOREIGN KEY (id_barang)
    REFERENCES barang(id_barang) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;



-- =====================================================================
-- BAGIAN 2 : DATA HIMA 2026 (BUKAN DATA DEMO BARANG)
-- =====================================================================
INSERT INTO periode_kepengurusan (id_periode, nama_periode, tanggal_mulai, tanggal_selesai, status_aktif) VALUES
(1,'Kepengurusan 2025','2025-01-01','2025-12-31',FALSE),
(2,'Kepengurusan 2026','2026-01-01','2026-12-31',TRUE);

INSERT INTO pengguna (id_pengguna, id_periode, nama, username, password_hash, peran) VALUES
(1, 1, 'PSDO Periode 2025', 'psdo_2025',  '$2y$10$9KNsMFVmnqDN/m/Cai4JReNmIxd0Qnn2xVgrzJSeRyl5T5PhmGfoa', 'psdo'),
(2, 2, 'Biro PSDO (Demo)',  'psdo_demo',  '$2y$10$9KNsMFVmnqDN/m/Cai4JReNmIxd0Qnn2xVgrzJSeRyl5T5PhmGfoa', 'psdo'),
(3, 2, 'BPH (Demo)',        'bph_demo',   '$2y$10$9KNsMFVmnqDN/m/Cai4JReNmIxd0Qnn2xVgrzJSeRyl5T5PhmGfoa', 'bph'),
(4, 2, 'Ketua HIMA (Demo)', 'ketua_demo', '$2y$10$9KNsMFVmnqDN/m/Cai4JReNmIxd0Qnn2xVgrzJSeRyl5T5PhmGfoa', 'ketua');

INSERT INTO kategori (id_kategori, nama_kategori, umur_pakai_tahun) VALUES
(1, 'Elektronik', 3),
(2, 'Audio & Musik', 3),
(3, 'Furnitur', 3),
(4, 'Perlengkapan Acara', 3),
(5, 'Perlengkapan Umum', 3),
(6, 'Alat Tulis Kantor', 3),
(7, 'Perlengkapan Kebersihan', 3),
(8, 'Persediaan Tanpa Kode', 3);

INSERT INTO barang (id_kategori, kode_inventaris, nama_barang, satuan, jumlah_total, jumlah_tersedia, lokasi, tanggal_perolehan, kondisi, biaya_sewa, keterangan) VALUES
(2, '001.02.2024', 'Kabel mic', 'Buah', 4, 0, 'Belum dicatat', NULL, 'rusak', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '002.02.2024', 'Microphone', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[STATUS BELUM DIVERIFIKASI] Sumber tidak mencantumkan status; nilai basis data "baik" hanya memenuhi batasan ENUM. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '003.02.2024', 'Lemari', 'Buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '004.02.2024', 'Kipas Angin', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '005.02.2024', 'Meja', 'Buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '006.02.2024', 'Kursi', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '007.02.2024', 'Galon', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '008.02.2024', 'Dispenser', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '009.02.2024', 'Bendera Merah Putih', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '010.02.2024', 'Bendera Hima', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Tambahan bendera hima dengan kode 010.02.2022 [STATUS BELUM DIVERIFIKASI] Sumber tidak mencantumkan status; nilai basis data "baik" hanya memenuhi batasan ENUM. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(7, '011.02.2024', 'Sapu', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '012.02.2024', 'Quran Kecil', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Stiker tidak di tempel [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '013.02.2024', 'Stand Banner', 'Buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Tambahan stand benner dengan kode 013.02.2022 (Rusak) dan 013.03.2022 [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '014.02.2024', 'Kotak P3K', 'Bundel', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '015.02.2024', 'Gorden', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '016.02.2024', 'Palu', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '017.02.2024', 'Kotak Infak', 'Buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '018.02.2024', 'Pompa Air', 'Buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '019.02.2024', 'Stempel Hima', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '020.02.2024', 'Rak buku', 'Buah', 5, 5, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '021.02.2024', 'Tupperware Tempat', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Tempat naro steples, lem kertas, jarum dll. [STATUS BELUM DIVERIFIKASI] Sumber tidak mencantumkan status; nilai basis data "baik" hanya memenuhi batasan ENUM. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '022.02.2024', 'Gunting', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '023.02.2024', 'Stapler', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '024.02.2024', 'Kabel VGA', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '025.02.2024', 'Gelas', 'lusin', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '026.02.2024', 'Shuttlekok', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[JUMLAH BELUM DICATAT] Sumber tidak mencantumkan jumlah; angka 0 hanya penanda teknis. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '027.02.2024', 'Sendok Plastik', 'Buah', 6, 6, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '028.02.2024', 'Sendok', 'Buah', 8, 8, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '029.02.2024', 'Garpu', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '030.02.2024', 'Piring', 'Buah', 6, 6, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '031.02.2024', 'Tongkat', 'Buah', 4, 4, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Panjang (2) Pendek (2) [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '032.02.2024', 'Nampan', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '033.02.2024', 'Tampah', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '034.02.2024', 'Converter HDMI', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '035.02.2024', 'Bendera suporter', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '037.02.2024', 'Sner Drum', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Paket dengan pemukulnya (0) [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '038.02.2024', 'Senter', 'Buah', 1, 0, 'Belum dicatat', NULL, 'rusak', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '039.02.2024', 'Palu Sidang', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '040.02.2024', 'Cutter', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '041.02.2024', 'Isi Cutter', 'Buah', 3, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: belum ketemu [BELUM DITEMUKAN] Tidak ditawarkan untuk peminjaman hingga diverifikasi. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '042.02.2024', 'Stampel Technofest', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '043.02.2024', 'kabel jack', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(6, '044.02.2024', 'Penghapus', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '045.02.2024', 'Sound', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '046.02.2024', 'Police line', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Bekas [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '046.02.2024-2', 'Baskom', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: belum ketemu [KODE SUMBER GANDA] Kode pada PDF: 046.02.2024; kode database sementara 046.02.2024-2. [BELUM DITEMUKAN] Tidak ditawarkan untuk peminjaman hingga diverifikasi. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(5, '046.02.2024-3', 'Mangkok', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: belum ketemu [KODE SUMBER GANDA] Kode pada PDF: 046.02.2024; kode database sementara 046.02.2024-3. [BELUM DITEMUKAN] Tidak ditawarkan untuk peminjaman hingga diverifikasi. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, 'TANPA-001', 'Mic Wireless', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] Kode asli pada PDF: -. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis.'),
(2, '047.03.2024', 'Mic Clip on Wireless', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(7, '048.06.2024', 'Kemoceng', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(7, '048.06.2024-2', 'Lap Pel', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SUMBER GANDA] Kode pada PDF: 048.06.2024; kode database sementara 048.06.2024-2. [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '050.09.2024', 'TOA', 'buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, 'Catatan HIMA: Baru [TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '051.12.2024', 'Stop kontak', 'buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '052.12.2024', 'Jack converter', 'buah', 3, 3, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '053.12.2024', 'Papan skor', 'buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '054.12.2024', 'Display port male to male', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(2, '055.03.2025', 'Kajon', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(1, '056.03.2025', 'LED strip', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(3, '057.03.2025', 'Meja kayu', 'Buah', 1, 1, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(4, '058.03.2025', 'pingpong', 'Buah', 2, 2, 'Belum dicatat', NULL, 'baik', 0, '[TARIF BELUM DITETAPKAN] Daftar resmi tidak memuat biaya sewa; 0 hanya penanda teknis. Tanggal pembelian: bulan/tahun tercantum dalam kode, tanggal persis belum diketahui.'),
(8, 'HP-001', 'Tissue', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-001 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-002', 'Rafia', 'Gulung', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-002 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-003', 'Solasi', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-003 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-004', 'Spidol', 'Buah', 5, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-004 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-005', 'Bolpoin', 'Buah', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-005 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-006', 'Tipe-X', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-006 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-007', 'Tinta Stempel', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-007 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-008', 'Tinta Spidol', 'Buah', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-008 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-009', 'Cat Tembok', 'Kaleng', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-009 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-010', 'Sedotan', 'Bungkus', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-010 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-011', 'Amplop Surat', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-011 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-012', 'Isi Stapler', 'Pak', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-012 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-013', 'Benang Abu-Abu', 'Gulung', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-013 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-014', 'Amplop Sertifikat', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-014 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-015', 'Jarum Pentul', 'Set', 3, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-015 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-016', 'Gunting Kuku', 'Buah', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-016 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-017', 'Glue Stik', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-017 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-018', 'Lem Cair', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-018 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-019', 'Label', 'Buah', 6, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-019 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-020', 'Mama Lemon', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-020 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-021', 'Baterai Toa', 'Buah', 6, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-021 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-022', 'Baterai A2', 'Buah', 19, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-022 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-023', 'Amplop Coklat', 'Buah', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-023 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-024', 'Origami', 'Pak', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-024 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-025', 'Lilin', 'Kardus', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-025 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-026', 'salonpas spray', 'buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-026 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-027', 'Hot In Cream', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-027 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-028', 'Promag', 'Strip', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-028 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-029', 'Antimo', 'Strip', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-029 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-030', 'Flutamol', 'Strip', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-030 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-031', 'Paracetamol', 'Strip', 3, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-031 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-032', 'Neozep', 'Strip', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-032 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-033', 'oksigen', 'Buah', 2, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-033 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-034', 'Diapet', 'Strip', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-034 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-035', 'Antasida Doen', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-035 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-036', 'Kassa Lipat', 'Pak', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-036 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-037', 'Paku payung', 'Pak', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-037 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-038', 'Kertas Minyak', 'Pak', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-038 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-039', 'Push pin', 'Pak', 0, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-039 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-040', 'Lem tembak', 'Buah', 3, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-040 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-041', 'Binder klip', 'Pak', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-041 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-042', 'paku', 'Buah', 5, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-042 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-043', 'penggaris', 'Buah', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-043 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]'),
(8, 'HP-044', 'Plastik', 'Pak', 1, 0, 'Belum dicatat', NULL, 'baik', 0, '[KODE SEMENTARA] HP-044 bukan kode resmi HIMA; tabel sumber tidak mencantumkan kode/kondisi. [STATUS BELUM DIVERIFIKASI] Nilai "baik" teknis. [BUKAN BARANG PINJAM] Persediaan ini tidak dipinjamkan. [TARIF BELUM DITETAPKAN]');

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
