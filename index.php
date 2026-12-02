<?php
require_once __DIR__ . '/includes/auth.php';

if (user()) redirect('laporan/dashboard.php');
?>
<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#173b75">
  <title>Inventaris HIMA Ilkom</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700;800&family=Outfit:wght@500;600;700;800&display=swap" rel="stylesheet">
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
  <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
  <link href="<?= url('assets/style.css') ?>" rel="stylesheet">
</head>
<body class="entry-page">
  <main class="entry-shell">
    <div class="entry-content">
      <div class="entry-logos" aria-label="Logo HIMA Ilkom dan Astasae">
        <span class="entry-logo entry-logo-hima">
          <img src="<?= url('assets/img/logo-hima-ilkom-fmipa.png') ?>" alt="HIMA Ilkom FMIPA UNNES">
        </span>
        <span class="entry-logo entry-logo-astasae">
          <img src="<?= url('assets/img/logo-astasae-2026.png') ?>" alt="Astasae HIMA Ilkom 2026">
        </span>
      </div>

      <div class="entry-intro">
        <span class="entry-kicker"><i class="bi bi-stars me-2"></i>HIMA ILKOM FMIPA UNNES</span>
        <h1>Selamat datang di<br><span>Inventaris HIMA Ilkom</span></h1>
        <p>Pilih akses sesuai kebutuhanmu. Mau mencari dan meminjam barang, atau mengelola inventaris sebagai pengurus? Semuanya bisa dimulai dari sini.</p>
      </div>

      <div class="entry-options">
        <a class="entry-option entry-option-user" href="<?= url('katalog.php') ?>">
          <span class="entry-option-icon"><i class="bi bi-search"></i></span>
          <span class="entry-option-copy">
            <span class="entry-option-label">SAYA PEMINJAM / PENGUNJUNG</span>
            <strong>Jelajahi Katalog Barang</strong>
            <span>Lihat barang yang tersedia, ajukan peminjaman, dan cek status pengajuanmu.</span>
            <span class="entry-option-action">Masuk ke katalog <i class="bi bi-arrow-right"></i></span>
          </span>
          <i class="bi bi-arrow-up-right entry-option-corner"></i>
        </a>

        <a class="entry-option entry-option-staff" href="<?= url('login.php') ?>">
          <span class="entry-option-icon"><i class="bi bi-person-workspace"></i></span>
          <span class="entry-option-copy">
            <span class="entry-option-label">SAYA PENGURUS HIMA</span>
            <strong>Masuk Dashboard Pengurus</strong>
            <span>Kelola data inventaris, proses peminjaman, pemeriksaan, dan laporan organisasi.</span>
            <span class="entry-option-action">Login pengurus <i class="bi bi-arrow-right"></i></span>
          </span>
          <i class="bi bi-arrow-up-right entry-option-corner"></i>
        </a>
      </div>

      <div class="entry-footer">
        <span><i class="bi bi-box-seam me-1"></i> Sistem Informasi Inventaris</span>
        <span>HIMA Ilmu Komputer · FMIPA UNNES</span>
      </div>
    </div>
  </main>
</body>
</html>
