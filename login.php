<?php
require_once __DIR__ . '/includes/auth.php';

if (user()) redirect('laporan/dashboard.php');

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $username = trim($_POST['username'] ?? '');
    $password = $_POST['password'] ?? '';

    // akun hanya bisa login jika periode kepengurusannya sedang aktif
    $stmt = $pdo->prepare(
        "SELECT p.id_pengguna, p.nama, p.username, p.password_hash, p.peran,
                pk.nama_periode, pk.status_aktif
         FROM pengguna p
         JOIN periode_kepengurusan pk ON pk.id_periode = p.id_periode
         WHERE p.username = ?"
    );
    $stmt->execute([$username]);
    $akun = $stmt->fetch();

    if (!$akun || !password_verify($password, $akun['password_hash'])) {
        $error = 'Username atau password salah.';
    } elseif (!$akun['status_aktif']) {
        $error = 'Akun ini milik periode kepengurusan yang sudah berakhir.';
    } else {
        session_regenerate_id(true);
        unset($akun['password_hash']);
        $_SESSION['user'] = $akun;
        redirect('laporan/dashboard.php');
    }
}
?>
<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Masuk · SIM Inventaris HIMA Ilkom</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700;800&family=Outfit:wght@500;600;700;800&display=swap" rel="stylesheet">
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
  <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
  <link href="<?= url('assets/style.css') ?>" rel="stylesheet">
</head>
<body>
<div class="login-page">

  <!-- panel kiri (layar lebar) -->
  <section class="login-side">
    <div class="login-welcome">
      <span class="login-eyebrow"><i class="bi bi-stars me-2"></i>PORTAL PENGURUS HIMA ILKOM</span>
      <div>
        <h2>Selamat datang kembali, Pengurus HIMA!</h2>
        <p class="mb-4">Yuk, kelola inventaris organisasi dengan lebih mudah. Perbarui data barang, pantau peminjaman, dan pastikan setiap perlengkapan tercatat dengan baik.</p>
        <div class="login-feature"><i class="bi bi-box-seam"></i> Kelola data dan ketersediaan barang</div>
        <div class="login-feature"><i class="bi bi-arrow-left-right"></i> Pantau pengajuan serta pengembalian</div>
        <div class="login-feature"><i class="bi bi-archive"></i> Simpan riwayat inventaris setiap periode</div>
      </div>
      <small class="login-side-footer"><i class="bi bi-heart-fill me-1"></i> Bersama menjaga inventaris HIMA Ilkom tetap tertata.</small>
    </div>
  </section>

  <!-- form -->
  <section class="login-main">
    <div class="login-card">
      <div class="login-brand-marks mb-4" aria-label="Identitas HIMA Ilkom">
        <span class="brand-mark brand-mark-hima">
          <img src="<?= url('assets/img/logo-hima-ilkom-fmipa.png') ?>" alt="HIMA Ilkom FMIPA UNNES">
        </span>
        <span class="brand-mark brand-mark-astasae">
          <img src="<?= url('assets/img/logo-astasae-2026.png') ?>" alt="Astasae HIMA Ilkom 2026">
        </span>
      </div>
      <div class="login-heading text-center">
        <h1 class="h3 fw-bold mb-1">Masuk sebagai Pengurus</h1>
        <p class="text-muted mb-4">Silakan masuk menggunakan akun kepengurusan HIMA Ilkom.</p>
      </div>

      <?php if ($error): ?>
        <div class="alert alert-danger py-2 small d-flex align-items-center gap-2">
          <i class="bi bi-exclamation-circle"></i><?= e($error) ?>
        </div>
      <?php endif; ?>

      <form method="post">
        <div class="mb-3">
          <label class="form-label small fw-semibold">Username</label>
          <input type="text" name="username" class="form-control" required autofocus
                 placeholder="mis. psdo_demo" value="<?= e($_POST['username'] ?? '') ?>">
        </div>
        <div class="mb-4">
          <label class="form-label small fw-semibold">Password</label>
          <input type="password" name="password" class="form-control" required placeholder="••••••••">
        </div>
        <button class="btn btn-primary w-100 py-2">Masuk</button>
      </form>

      <a href="<?= url('index.php') ?>" class="login-back-link"><i class="bi bi-arrow-left me-1"></i>Kembali ke pilihan akses</a>

      <div class="demo-box mt-4">
        <div class="fw-semibold mb-1"><i class="bi bi-info-circle me-1"></i>Akun uji coba</div>
        <code>psdo_demo</code> <code>bph_demo</code> <code>ketua_demo</code><br>
        <span class="text-muted">password: <code>hima2026</code></span>
      </div>
    </div>
  </section>
</div>
</body>
</html>
