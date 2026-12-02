<?php
require_once __DIR__ . '/../includes/auth.php';
require_role(['psdo', 'bph', 'ketua']);
require_once __DIR__ . '/report_data.php';

$error = '';
try {
    $filters = laporan_filters($_GET);
} catch (InvalidArgumentException $ex) {
    $error = $ex->getMessage();
    $filters = laporan_filters(['jenis' => $_GET['jenis'] ?? 'inventaris']);
}
$jenis = $filters['jenis'];
$types = laporan_types();
$report = $types[$jenis];
$data = laporan_rows($pdo, $filters);
$categories = $pdo->query('SELECT id_kategori, nama_kategori FROM kategori ORDER BY nama_kategori')->fetchAll(PDO::FETCH_ASSOC);
$periods = $pdo->query('SELECT id_periode, nama_periode FROM periode_kepengurusan ORDER BY tanggal_mulai DESC')->fetchAll(PDO::FETCH_ASSOC);

$title = 'Laporan Inventaris';
$subtitle = 'Pilih jenis laporan, atur filter, lalu cetak atau unduh data sesuai kebutuhan.';
$active = 'laporan';
require __DIR__ . '/../includes/header.php';
// Orientasi landscape hanya diterapkan ketika mencetak halaman laporan ini.
?><style media="print">@page { size: A4 landscape; margin: 12mm; }</style><?php

$periodeAktif = array_values(array_filter($periods, fn($p) => (int)$p['id_periode'] === $filters['periode']));
$filterNote = [];
if ($filters['mulai'] && in_array($jenis, ['transaksi','peminjaman'], true)) $filterNote[] = 'Dari ' . tgl($filters['mulai']);
if ($filters['akhir'] && in_array($jenis, ['transaksi','peminjaman'], true)) $filterNote[] = 'Sampai ' . tgl($filters['akhir']);
if ($jenis === 'arsip' && $periodeAktif) $filterNote[] = $periodeAktif[0]['nama_periode'];
if ($filters['cari']) $filterNote[] = 'Pencarian: ' . $filters['cari'];
$exportUrl = url('laporan/export.php') . '?' . http_build_query($filters);

$recap = [['Jumlah baris', number_format(count($data),0,',','.'), 'bi-table', 'tone-blue']];
if (in_array($jenis, ['inventaris','kondisi'], true)) {
    $recap[] = ['Jumlah unit', number_format(array_sum(array_map(fn($r)=>(int)$r['jumlah'], $data)),0,',','.'), 'bi-boxes', 'tone-cyan'];
    $recap[] = ['Barang rusak / hilang', count(array_filter($data, fn($r)=>in_array($r['kondisi'], ['rusak','hilang'], true))), 'bi-exclamation-triangle', 'tone-amber'];
} elseif ($jenis === 'transaksi') {
    $recap[] = ['Unit masuk', array_sum(array_map(fn($r)=>$r['jenis']==='masuk'?(int)$r['jumlah']:0, $data)), 'bi-box-arrow-in-down', 'tone-green'];
    $recap[] = ['Unit keluar', array_sum(array_map(fn($r)=>$r['jenis']==='keluar'?(int)$r['jumlah']:0, $data)), 'bi-box-arrow-up', 'tone-red'];
} elseif ($jenis === 'peminjaman') {
    $recap[] = ['Belum kembali', count(array_filter($data,fn($r)=>$r['status']!=='kembali')), 'bi-clock-history', 'tone-amber'];
    $recap[] = ['Total biaya tercatat', rupiah(array_sum(array_map(fn($r)=>(float)$r['biaya'], $data))), 'bi-cash-stack', 'tone-green'];
} elseif ($jenis === 'arsip') {
    $recap[] = ['Unit dalam arsip', number_format(array_sum(array_map(fn($r)=>(int)$r['jumlah'], $data)),0,',','.'), 'bi-archive', 'tone-green'];
}
?>

<?php if ($error): ?>
  <div class="alert alert-warning"><i class="bi bi-exclamation-triangle me-2"></i><?= e($error) ?> Filter tanggal telah direset.</div>
<?php endif; ?>

<div class="laporan-tabs" aria-label="Jenis laporan">
  <?php foreach ($types as $key => $definition): ?>
    <a href="<?= e(url('laporan/index.php') . '?jenis=' . rawurlencode($key)) ?>"
       class="laporan-tab <?= $jenis === $key ? 'active' : '' ?>"
       <?= $jenis === $key ? 'aria-current="page"' : '' ?>>
      <i class="bi <?= e($definition['icon']) ?>"></i><span><?= e($definition['label']) ?></span>
    </a>
  <?php endforeach; ?>
</div>

<div class="card mb-3 laporan-filter-card">
  <div class="card-header"><span><i class="bi bi-sliders me-2"></i>Filter Laporan</span><span class="hint">Hasil diperbarui setelah klik Tampilkan</span></div>
  <form action="<?= url('laporan/index.php') ?>" method="get" class="laporan-filters">
    <input type="hidden" name="jenis" value="<?= e($jenis) ?>">
    <div class="laporan-field laporan-search">
      <label for="lap-cari" class="form-label">Cari barang / nama</label>
      <input id="lap-cari" type="search" class="form-control" name="cari" value="<?= e($filters['cari']) ?>" placeholder="Cari nama atau kode...">
    </div>
    <?php if (in_array($jenis, ['inventaris','kondisi'], true)): ?>
      <div class="laporan-field">
        <label for="lap-kat" class="form-label">Kategori</label>
        <select id="lap-kat" class="form-select" name="kategori">
          <option value="">Semua kategori</option>
          <?php foreach ($categories as $category): ?>
            <option value="<?= (int)$category['id_kategori'] ?>" <?= sel($filters['kategori'], $category['id_kategori']) ?>><?= e($category['nama_kategori']) ?></option>
          <?php endforeach; ?>
        </select>
      </div>
      <div class="laporan-field">
        <label for="lap-condition" class="form-label">Kondisi</label>
        <select id="lap-condition" class="form-select" name="kondisi">
          <option value="">Semua kondisi</option>
          <?php foreach (['baik'=>'Baik','rusak'=>'Rusak','hilang'=>'Hilang'] as $key=>$value): ?>
            <option value="<?= e($key) ?>" <?= sel($filters['kondisi'], $key) ?>><?= e($value) ?></option>
          <?php endforeach; ?>
        </select>
      </div>
    <?php elseif ($jenis === 'transaksi'): ?>
      <div class="laporan-field">
        <label for="lap-arah" class="form-label">Jenis transaksi</label>
        <select id="lap-arah" class="form-select" name="arah">
          <option value="">Masuk & keluar</option>
          <option value="masuk" <?= sel($filters['arah'], 'masuk') ?>>Masuk</option>
          <option value="keluar" <?= sel($filters['arah'], 'keluar') ?>>Keluar</option>
        </select>
      </div>
    <?php elseif ($jenis === 'peminjaman'): ?>
      <div class="laporan-field">
        <label for="lap-status" class="form-label">Status peminjaman</label>
        <select id="lap-status" class="form-select" name="status">
          <option value="">Semua status</option>
          <?php foreach (['dipinjam'=>'Dipinjam','terlambat'=>'Terlambat','kembali'=>'Sudah kembali'] as $key=>$value): ?>
            <option value="<?= e($key) ?>" <?= sel($filters['status'], $key) ?>><?= e($value) ?></option>
          <?php endforeach; ?>
        </select>
      </div>
    <?php elseif ($jenis === 'arsip'): ?>
      <div class="laporan-field">
        <label for="lap-periode" class="form-label">Periode kepengurusan</label>
        <select id="lap-periode" class="form-select" name="periode">
          <option value="">Semua periode</option>
          <?php foreach ($periods as $p): ?>
            <option value="<?= (int)$p['id_periode'] ?>" <?= sel($filters['periode'], $p['id_periode']) ?>><?= e($p['nama_periode']) ?></option>
          <?php endforeach; ?>
        </select>
      </div>
    <?php endif; ?>
    <?php if (in_array($jenis, ['transaksi','peminjaman'], true)): ?>
      <div class="laporan-field"><label for="lap-mulai" class="form-label">Dari tanggal</label><input id="lap-mulai" class="form-control" type="date" name="mulai" value="<?= e($filters['mulai']) ?>"></div>
      <div class="laporan-field"><label for="lap-akhir" class="form-label">Sampai tanggal</label><input id="lap-akhir" class="form-control" type="date" name="akhir" value="<?= e($filters['akhir']) ?>"></div>
    <?php endif; ?>
    <div class="laporan-field laporan-filter-actions">
      <button type="submit" class="btn btn-primary"><i class="bi bi-funnel me-1"></i>Tampilkan</button>
      <a class="btn btn-light" href="<?= e(url('laporan/index.php') . '?jenis=' . rawurlencode($jenis)) ?>">Reset</a>
    </div>
  </form>
</div>

<div class="laporan-summary row g-3 mb-3">
  <?php foreach ($recap as [$label,$value,$icon,$tone]): ?>
    <div class="col-sm-6 col-lg-4"><div class="card h-100"><div class="stat">
      <div class="stat-icon <?= e($tone) ?>"><i class="bi <?= e($icon) ?>"></i></div>
      <div><div class="stat-value laporan-stat-value"><?= e($value) ?></div><div class="stat-label"><?= e($label) ?></div></div>
    </div></div></div>
  <?php endforeach; ?>
</div>

<div class="laporan-print-heading">
  <h2>HIMA ILMU KOMPUTER — FMIPA UNNES</h2>
  <h3><?= e($report['label']) ?></h3>
  <p>Dicetak pada <?= e(date('d/m/Y H:i')) ?> WIB<?= $filterNote ? ' · ' . e(implode(' · ', $filterNote)) : '' ?></p>
</div>

<div class="card laporan-data-card">
  <div class="card-header laporan-result-header">
    <div>
      <div class="laporan-result-title"><i class="bi <?= e($report['icon']) ?> me-2"></i><?= e($report['label']) ?></div>
      <div class="hint mt-1"><?= e($report['note']) ?></div>
    </div>
    <div class="laporan-export-actions">
      <button type="button" class="btn btn-light" onclick="window.print()"><i class="bi bi-printer me-1"></i>Cetak / Simpan PDF</button>
      <a href="<?= e($exportUrl) ?>" class="btn btn-success"><i class="bi bi-file-earmark-spreadsheet me-1"></i>Unduh Excel (CSV)</a>
    </div>
  </div>
  <div class="laporan-subline">
    <span><i class="bi bi-list-check me-1"></i><?= number_format(count($data),0,',','.') ?> baris data</span>
    <?php if ($filterNote): ?><span><?= e(implode(' · ', $filterNote)) ?></span><?php endif; ?>
    <span class="ms-auto">Sumber: Basis data SIM Inventaris HIMA Ilkom</span>
  </div>
  <div class="table-responsive">
    <table class="table laporan-table">
      <thead><tr>
        <th class="text-center">No.</th>
        <?php foreach ($report['columns'] as $label): ?><th><?= e($label) ?></th><?php endforeach; ?>
      </tr></thead>
      <tbody>
        <?php foreach ($data as $i=>$row): ?>
          <tr><td class="text-center text-muted"><?= $i+1 ?></td>
            <?php foreach ($report['columns'] as $key=>$label): ?>
              <td>
                <?php if (in_array($key, ['kondisi', 'hasil_periksa','status','jenis'], true) && !empty($row[$key])): ?>
                  <?= badge($row[$key]) ?>
                <?php else: ?>
                  <?= e(laporan_value($key, $row[$key] ?? null)) ?>
                <?php endif; ?>
              </td>
            <?php endforeach; ?>
          </tr>
        <?php endforeach; ?>
        <?php if (!$data): ?>
          <tr><td class="empty" colspan="<?= count($report['columns']) + 1 ?>"><i class="bi bi-inbox fs-3 d-block mb-2"></i>Belum ada data yang sesuai dengan filter laporan ini.</td></tr>
        <?php endif; ?>
      </tbody>
    </table>
  </div>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>
