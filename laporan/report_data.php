<?php
/**
 * Penyedia data laporan berbasis tabel aplikasi, tanpa penulisan ulang data.
 * File ini sengaja tidak mengimpor auth agar fungsi filter/SQL dapat diuji tanpa MySQL.
 */
function laporan_types(): array {
    return [
        'inventaris' => ['label'=>'Inventaris Barang', 'icon'=>'bi-box-seam',
            'note'=>'Daftar barang terkini, termasuk persediaan dan barang yang perlu diverifikasi.',
            'columns'=>['kode'=>'Kode','nama'=>'Nama barang','kategori'=>'Kategori','jumlah'=>'Jumlah total','tersedia'=>'Tersedia','satuan'=>'Satuan','kondisi'=>'Kondisi','lokasi'=>'Lokasi','keterangan'=>'Keterangan']],
        'transaksi' => ['label'=>'Barang Masuk & Keluar', 'icon'=>'bi-arrow-left-right',
            'note'=>'Pencatatan penambahan dan pengurangan jumlah barang, tidak termasuk peminjaman.',
            'columns'=>['tanggal'=>'Tanggal','kode'=>'Kode','nama'=>'Barang','jenis'=>'Jenis','jumlah'=>'Jumlah','satuan'=>'Satuan','petugas'=>'Petugas','keterangan'=>'Keterangan']],
        'peminjaman' => ['label'=>'Peminjaman', 'icon'=>'bi-journal-arrow-up',
            'note'=>'Daftar transaksi peminjaman; keterlambatan dihitung berdasarkan tanggal jatuh tempo.',
            'columns'=>['nomor'=>'No.','peminjam'=>'Peminjam','instansi'=>'Instansi','barang'=>'Barang dipinjam','tanggal_pinjam'=>'Tanggal pinjam','jatuh_tempo'=>'Jatuh tempo','tanggal_kembali'=>'Tanggal kembali','status'=>'Status','biaya'=>'Total biaya']],
        'kondisi' => ['label'=>'Kondisi & Pemeriksaan', 'icon'=>'bi-clipboard-check',
            'note'=>'Kondisi barang saat ini dan hasil pemeriksaan terakhir jika tersedia.',
            'columns'=>['kode'=>'Kode','nama'=>'Barang','kategori'=>'Kategori','jumlah'=>'Jumlah','kondisi'=>'Kondisi terkini','tanggal_periksa'=>'Pemeriksaan terakhir','jenis_pemeriksaan'=>'Jenis pemeriksaan','hasil_periksa'=>'Hasil terakhir','tindakan'=>'Tindakan']],
        'arsip' => ['label'=>'Arsip Periode', 'icon'=>'bi-archive',
            'note'=>'Data inventaris yang sudah diarsipkan pada periode kepengurusan tertentu.',
            'columns'=>['periode'=>'Periode','tanggal_arsip'=>'Tanggal arsip','kode'=>'Kode','nama'=>'Barang','jumlah'=>'Jumlah saat arsip','kondisi'=>'Kondisi saat arsip']],
    ];
}

function laporan_param($value): string {
    return is_scalar($value) ? trim((string)$value) : '';
}

function laporan_filters(array $get): array {
    $type = laporan_param($get['jenis'] ?? 'inventaris');
    if (!isset(laporan_types()[$type])) $type = 'inventaris';
    $mulai = laporan_param($get['mulai'] ?? '');
    $akhir = laporan_param($get['akhir'] ?? '');
    foreach (['Tanggal awal'=>$mulai, 'Tanggal akhir'=>$akhir] as $label=>$date) {
        if ($date === '') continue;
        $d = DateTimeImmutable::createFromFormat('!Y-m-d', $date);
        if (!$d || $d->format('Y-m-d') !== $date) {
            throw new InvalidArgumentException("$label tidak valid. Gunakan tanggal yang benar.");
        }
    }
    if ($mulai !== '' && $akhir !== '' && $mulai > $akhir) {
        throw new InvalidArgumentException('Tanggal akhir tidak boleh mendahului tanggal awal.');
    }
    $kondisi = laporan_param($get['kondisi'] ?? '');
    $status = laporan_param($get['status'] ?? '');
    $arah = laporan_param($get['arah'] ?? '');
    $kategori = laporan_param($get['kategori'] ?? '');
    $periode = laporan_param($get['periode'] ?? '');
    return [
        'jenis'=>$type,
        'cari'=>function_exists('mb_substr') ? mb_substr(laporan_param($get['cari'] ?? ''), 0, 100) : substr(laporan_param($get['cari'] ?? ''), 0, 100),
        'mulai'=>$mulai, 'akhir'=>$akhir,
        'kondisi'=>in_array($kondisi, ['baik','rusak','hilang'], true) ? $kondisi : '',
        'status'=>in_array($status, ['dipinjam','kembali','terlambat'], true) ? $status : '',
        'arah'=>in_array($arah, ['masuk','keluar'], true) ? $arah : '',
        'kategori'=>ctype_digit($kategori) && (int)$kategori > 0 ? (int)$kategori : 0,
        'periode'=>ctype_digit($periode) && (int)$periode > 0 ? (int)$periode : 0,
    ];
}

/** @return array{0:string,1:array} Query SQL dan parameter terikat PDO. */
function laporan_query(array $f): array {
    $type = $f['jenis'];
    $where = [];
    $params = [];
    $cari = $f['cari'];
    $mulai = $f['mulai'];
    $akhir = $f['akhir'];

    if ($type === 'inventaris') {
        $sql = "SELECT b.kode_inventaris AS kode, b.nama_barang AS nama, k.nama_kategori AS kategori,
                       b.jumlah_total AS jumlah, b.jumlah_tersedia AS tersedia, b.satuan,
                       b.kondisi, b.lokasi, b.keterangan
                FROM barang b JOIN kategori k ON k.id_kategori = b.id_kategori";
        if ($f['kategori']) { $where[]='b.id_kategori = ?'; $params[]=$f['kategori']; }
        if ($f['kondisi']) { $where[]='b.kondisi = ?'; $params[]=$f['kondisi']; }
        if ($cari !== '') { $where[]='(b.nama_barang LIKE ? OR b.kode_inventaris LIKE ?)'; array_push($params,"%$cari%","%$cari%"); }
        $sort = 'k.nama_kategori, b.nama_barang';
    } elseif ($type === 'transaksi') {
        $sql = "SELECT t.tanggal, b.kode_inventaris AS kode, b.nama_barang AS nama,
                       t.jenis, t.jumlah, b.satuan, u.nama AS petugas, t.keterangan
                FROM transaksi_barang t
                JOIN barang b ON b.id_barang=t.id_barang
                JOIN pengguna u ON u.id_pengguna=t.id_pengguna";
        if ($f['arah']) { $where[]='t.jenis = ?'; $params[]=$f['arah']; }
        if ($mulai) { $where[]='t.tanggal >= ?'; $params[]=$mulai; }
        if ($akhir) { $where[]='t.tanggal <= ?'; $params[]=$akhir; }
        if ($cari !== '') { $where[]='(b.nama_barang LIKE ? OR b.kode_inventaris LIKE ? OR t.keterangan LIKE ?)'; array_push($params,"%$cari%","%$cari%","%$cari%"); }
        $sort = 't.tanggal DESC, t.id_transaksi DESC';
    } elseif ($type === 'peminjaman') {
        $statusSql = "CASE WHEN p.tanggal_kembali IS NOT NULL THEN 'kembali'
                           WHEN p.tanggal_jatuh_tempo < CURDATE() THEN 'terlambat'
                           ELSE 'dipinjam' END";
        $sql = "SELECT CONCAT('PJ-', LPAD(p.id_peminjaman, 4, '0')) AS nomor,
                       pj.nama AS peminjam, pj.instansi,
                       (SELECT GROUP_CONCAT(CONCAT(d.jumlah, ' x ', b.nama_barang) ORDER BY b.nama_barang SEPARATOR ', ')
                        FROM detail_peminjaman d JOIN barang b ON b.id_barang=d.id_barang
                        WHERE d.id_peminjaman=p.id_peminjaman) AS barang,
                       p.tanggal_pinjam, p.tanggal_jatuh_tempo AS jatuh_tempo,
                       p.tanggal_kembali, $statusSql AS status, p.total_biaya AS biaya
                FROM peminjaman p JOIN peminjam pj ON pj.id_peminjam=p.id_peminjam";
        if ($f['status']) { $where[]="($statusSql) = ?"; $params[]=$f['status']; }
        if ($mulai) { $where[]='p.tanggal_pinjam >= ?'; $params[]=$mulai; }
        if ($akhir) { $where[]='p.tanggal_pinjam <= ?'; $params[]=$akhir; }
        if ($cari !== '') { $where[]='(pj.nama LIKE ? OR pj.instansi LIKE ?)'; array_push($params,"%$cari%","%$cari%"); }
        $sort = 'p.tanggal_pinjam DESC, p.id_peminjaman DESC';
    } elseif ($type === 'kondisi') {
        $sql = "SELECT b.kode_inventaris AS kode, b.nama_barang AS nama, k.nama_kategori AS kategori,
                       b.jumlah_total AS jumlah, b.kondisi, pe.tanggal_periksa,
                       CASE WHEN pe.jenis = 'pkm_service' THEN 'PKM Service'
                            WHEN pe.jenis = 'insidental' THEN 'Insidental' ELSE NULL END AS jenis_pemeriksaan,
                       dp.kondisi AS hasil_periksa, dp.tindakan
                FROM barang b JOIN kategori k ON k.id_kategori=b.id_kategori
                LEFT JOIN detail_pemeriksaan dp ON dp.id_detail_periksa = (
                    SELECT dp2.id_detail_periksa FROM detail_pemeriksaan dp2
                    JOIN pemeriksaan pe2 ON pe2.id_pemeriksaan=dp2.id_pemeriksaan
                    WHERE dp2.id_barang=b.id_barang
                    ORDER BY pe2.tanggal_periksa DESC, dp2.id_detail_periksa DESC LIMIT 1
                )
                LEFT JOIN pemeriksaan pe ON pe.id_pemeriksaan=dp.id_pemeriksaan";
        if ($f['kategori']) { $where[]='b.id_kategori = ?'; $params[]=$f['kategori']; }
        if ($f['kondisi']) { $where[]='b.kondisi = ?'; $params[]=$f['kondisi']; }
        if ($cari !== '') { $where[]='(b.nama_barang LIKE ? OR b.kode_inventaris LIKE ?)'; array_push($params,"%$cari%","%$cari%"); }
        $sort = 'b.kondisi DESC, k.nama_kategori, b.nama_barang';
    } elseif ($type === 'arsip') {
        $sql = "SELECT pk.nama_periode AS periode, a.tanggal_arsip,
                       b.kode_inventaris AS kode, b.nama_barang AS nama,
                       a.jumlah, a.kondisi
                FROM arsip_inventaris a
                JOIN periode_kepengurusan pk ON pk.id_periode=a.id_periode
                JOIN barang b ON b.id_barang=a.id_barang";
        if ($f['periode']) { $where[]='a.id_periode = ?'; $params[]=$f['periode']; }
        if ($cari !== '') { $where[]='(b.nama_barang LIKE ? OR b.kode_inventaris LIKE ?)'; array_push($params,"%$cari%","%$cari%"); }
        $sort = 'pk.tanggal_mulai DESC, a.tanggal_arsip DESC, b.nama_barang';
    } else {
        throw new InvalidArgumentException('Jenis laporan tidak dikenali.');
    }
    if ($where) $sql .= ' WHERE ' . implode(' AND ', $where);
    return [$sql . ' ORDER BY ' . $sort, $params];
}

function laporan_rows(PDO $pdo, array $filters): array {
    [$sql, $params] = laporan_query($filters);
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchAll(PDO::FETCH_ASSOC);
}

function laporan_value(string $key, $value): string {
    if ($value === null || $value === '') return '-';
    if (in_array($key, ['tanggal','tanggal_pinjam','jatuh_tempo','tanggal_kembali','tanggal_periksa','tanggal_arsip'], true)) {
        return date('d/m/Y', strtotime((string)$value));
    }
    if ($key === 'biaya') return 'Rp ' . number_format((float)$value, 0, ',', '.');
    if (in_array($key, ['jumlah', 'tersedia'], true)) return number_format((float)$value, 0, ',', '.');
    return (string)$value;
}

/** Lindungi isi sel ekspor Excel dari rumus yang berasal dari input pengguna. */
function laporan_csv_safe(string $value): string {
    return preg_match('/^\s*[=+\-@]/u', $value) ? "'" . $value : $value;
}
