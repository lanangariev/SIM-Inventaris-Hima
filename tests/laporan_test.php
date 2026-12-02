<?php
// Jalankan: php tests/laporan_test.php
require_once __DIR__ . '/../laporan/report_data.php';
function check($ok, $message) {
    if (!$ok) { fwrite(STDERR, "GAGAL: $message\n"); exit(1); }
}
$types = laporan_types();
check(count($types) === 5, 'Lima jenis laporan tersedia');
check(isset($types['inventaris'], $types['transaksi'], $types['peminjaman'], $types['kondisi'], $types['arsip']), 'Jenis laporan sesuai rancangan');
$f = laporan_filters(['jenis' => 'arsip', 'periode' => '2', 'cari' => '  Kabel  ']);
check($f['jenis'] === 'arsip' && $f['periode'] === 2 && $f['cari'] === 'Kabel', 'Filter arsip dinormalisasi');
[$sql, $params] = laporan_query($f);
check(str_contains($sql, 'a.id_periode = ?') && in_array(2, $params, true), 'Arsip memfilter periode melalui parameter query');
$f = laporan_filters(['jenis'=>'inventaris', 'kategori'=>'2', 'kondisi'=>'rusak', 'cari'=>"abc%' OR 1=1 --"]);
[$sql, $params] = laporan_query($f);
check(str_contains($sql, 'b.id_kategori = ?') && str_contains($sql, 'b.kondisi = ?'), 'Filter inventaris menggunakan placeholder SQL');
check(!str_contains($sql, 'OR 1=1'), 'Input pencarian tidak masuk ke teks SQL');
check(in_array('%abc%\' OR 1=1 --%', $params, true), 'Pencarian terikat sebagai nilai');
check(laporan_filters(['jenis'=>'jahat'])['jenis'] === 'inventaris', 'Jenis laporan tidak dikenal ditolak');
check(laporan_filters(['jenis'=>'peminjaman', 'status'=>'apapun'])['status'] === '', 'Status tidak dikenal ditolak');
try { laporan_filters(['jenis'=>'transaksi','mulai'=>'2026-02-31']); check(false, 'Tanggal tidak valid ditolak'); }
catch (InvalidArgumentException $e) { check(true, 'Tanggal invalid'); }
try { laporan_filters(['jenis'=>'transaksi','mulai'=>'2026-12-01','akhir'=>'2026-11-01']); check(false,'Rentang tanggal terbalik ditolak'); }
catch (InvalidArgumentException $e) { check(true, 'Rentang invalid'); }
check(laporan_csv_safe('=1+1') === "'=1+1", 'Formula CSV diawali apostrof');
check(laporan_csv_safe(' +SUM(A1:A2)') === "' +SUM(A1:A2)", 'Formula dengan spasi dilindungi');
check(laporan_csv_safe('Barang') === 'Barang', 'Teks normal tidak diubah');
foreach ($types as $type => $_) {
  $f = laporan_filters(['jenis'=>$type]);
  [$sql, $params] = laporan_query($f);
  check(str_contains($sql, 'SELECT') && str_contains($sql, 'ORDER BY'), "Query $type tersedia");
}
$sidebar = file_get_contents(__DIR__ . '/../includes/header.php');
$page = file_get_contents(__DIR__ . '/../laporan/index.php');
$csv = file_get_contents(__DIR__ . '/../laporan/export.php');
check(str_contains($sidebar, "'laporan/index.php'") && str_contains($sidebar, "'bi-file-earmark-bar-graph'"), 'Menu Laporan tersedia di sidebar');
check(str_contains($page, "require_role(['psdo', 'bph', 'ketua'])"), 'Semua aktor internal berhak membuka laporan');
check(str_contains($csv, "require_role(['psdo', 'bph', 'ketua'])"), 'Ekspor CSV dilindungi hak akses');
check(str_contains($page, 'window.print()') && str_contains($page, 'laporan/export.php'), 'Opsi cetak PDF dan unduh CSV ada');
print "OK: seluruh pemeriksaan modul laporan lulus.\n";
