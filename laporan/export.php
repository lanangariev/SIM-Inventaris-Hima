<?php
// Unduh CSV kompatibel Excel sesuai filter dan hak akses halaman laporan.
require_once __DIR__ . '/../includes/auth.php';
require_role(['psdo', 'bph', 'ketua']);
require_once __DIR__ . '/report_data.php';

try {
    $filters = laporan_filters($_GET);
} catch (InvalidArgumentException $ex) {
    http_response_code(422);
    exit('Filter tidak valid: ' . e($ex->getMessage()));
}
$definition = laporan_types()[$filters['jenis']];
$data = laporan_rows($pdo, $filters);
$filename = 'Laporan_' . ucfirst($filters['jenis']) . '_' . date('Ymd_His') . '.csv';
header('Content-Type: text/csv; charset=utf-8');
header('Content-Disposition: attachment; filename="' . $filename . '"');
header('Cache-Control: no-store, max-age=0');
header('X-Content-Type-Options: nosniff');

$out = fopen('php://output', 'wb');
fwrite($out, "\xEF\xBB\xBF");
fwrite($out, "sep=;\r\n"); // Agar Excel Indonesia membaca kolom bertanda titik koma.
fputcsv($out, ['No.', ...array_values($definition['columns'])], ';', '"', '');
foreach ($data as $idx => $row) {
    $cells = [$idx+1];
    foreach ($definition['columns'] as $key=>$label) {
        $cells[] = laporan_csv_safe(laporan_value($key, $row[$key] ?? null));
    }
    fputcsv($out, $cells, ';', '"', '');
}
fclose($out);
exit;
