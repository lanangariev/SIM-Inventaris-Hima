/*
 * Tabel responsif otomatis.
 * Jika sebuah tabel terlalu lebar untuk layar (biasanya di HP), setiap baris
 * diubah menjadi "kartu" dengan label kolom di kiri dan nilainya di kanan.
 * Tidak perlu mengubah PHP: label diambil dari <th> di <thead>.
 * Tambahkan class "no-stack" pada <table> jika ingin tetap tampil sebagai tabel.
 */
(function () {
  var BREAKPOINT = 768;   // hanya berlaku di layar lebih kecil dari ini

  function beriLabel(table) {
    if (table.dataset.labeled) return;
    var heads = [];
    table.querySelectorAll('thead th').forEach(function (th) {
      var span = parseInt(th.getAttribute('colspan') || '1', 10);
      for (var i = 0; i < span; i++) heads.push(th.textContent.trim());
    });
    table.querySelectorAll('tbody tr').forEach(function (tr) {
      var col = 0;
      Array.prototype.forEach.call(tr.children, function (td) {
        var span = parseInt(td.getAttribute('colspan') || '1', 10);
        if (span > 1) td.classList.add('cell-span');
        else if (heads[col]) td.setAttribute('data-label', heads[col]);
        if (td.querySelector('.cell-main') || td.classList.contains('cell-main')) td.classList.add('cell-title');
        if (td.querySelector('input:not([type=checkbox]):not([type=hidden]), select, textarea')) td.classList.add('cell-input');
        col += span;
      });
    });
    table.dataset.labeled = '1';
  }

  function atur() {
    var kecil = window.innerWidth < BREAKPOINT;
    document.querySelectorAll('table.table').forEach(function (table) {
      if (table.classList.contains('no-stack')) return;
      beriLabel(table);
      table.classList.remove('is-stacked');
      if (!kecil) return;
      var wadah = table.parentElement;
      // tumpuk hanya jika tabel tidak muat; tabel kecil (2-3 kolom) tetap apa adanya
      // tabel berisi isian (select/input) selalu ditumpuk agar mudah diisi di HP
      var adaIsian = table.querySelector('tbody .cell-input');
      if (adaIsian || table.scrollWidth > wadah.clientWidth + 2) table.classList.add('is-stacked');
    });
  }

  var timer;
  window.addEventListener('resize', function () { clearTimeout(timer); timer = setTimeout(atur, 120); });
  document.addEventListener('DOMContentLoaded', atur);
  // baris yang ditambah lewat tombol "Tambah barang" perlu label juga
  document.addEventListener('click', function (e) {
    if (e.target.closest('#tambah-baris')) setTimeout(function () {
      document.querySelectorAll('table.table').forEach(function (t) { delete t.dataset.labeled; });
      atur();
    }, 0);
  });
})();
