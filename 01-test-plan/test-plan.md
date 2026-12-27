# Test Plan — Firefly III Personal Finance & Double-Entry Testing

| Informasi | Detail |
| :--- | :--- |
| **System Under Test (SUT)** | Firefly III `v6.7.21` (Docker image `fireflyiii/core:latest` pada saat pengambilan *baseline*; PHP `8.6.1`, OS `Linux`, driver `pgsql`) |
| **Domain** | Personal Finance / Double-Entry Accounting Simulation |
| **Disusun oleh** | Jaenal Arifin |
| **Versi Dokumen** | 1.1 |
| **Tanggal** | 27 Desember 2026 (*baseline* awal: 21 Desember 2026) |
| **Periode Data Uji** | Desember 2026 (`2026-12-01` s.d. `2026-12-31`) — termasuk verifikasi filter `November 2026` |

---

## 1. Tujuan Pengujian
Dokumen ini menetapkan ruang lingkup, pendekatan, lingkungan uji, data awal, kriteria kelulusan, dan standar pelaporan *defect* untuk pengujian fungsional, API, dan validasi basis data pada aplikasi **Firefly III `v6.7.21`**. Fokus utama pengujian adalah memastikan keamanan alur autentikasi dasar, konsistensi perhitungan akuntansi *double-entry*, ketepatan nominal dan aturan desimal mata uang Rupiah (`IDR`), pengelolaan anggaran (*budget*), serta kesesuaian data di antara tiga lapisan: **UI → REST API → Database PostgreSQL**.

---

## 2. Ruang Lingkup Pengujian

### 2.1 In-Scope (Diuji)
* **Autentikasi & Kontrol Akses (`TC-AUTH-01` s.d. `TC-AUTH-06`):** login valid/tidak valid, validasi kolom kosong, perilaku akses halaman setelah *logout*, pembatasan percobaan login salah berulang (*rate limiting*), serta penguncian halaman pendaftaran (`/register`) setelah akun utama dibuat.
* **Manajemen Akun & Saldo Awal (`TC-ACC-01` s.d. `TC-ACC-05`):** pengecekan tampilan dan konsistensi saldo akun *Asset*, *Expense*, dan *Revenue* terhadap data awal, verifikasi pengaturan mata uang utama `IDR` (`2` desimal), serta validasi pembuatan akun baru (nama duplikat dan kolom nama kosong).
* **Transaksi Keuangan Inti:**
  * *Deposit* (`TC-DEP-01` s.d. `TC-DEP-05`): pemasukan dari akun *Revenue* ke akun *Asset*, termasuk uji nominal batas terkecil dan aturan desimal.
  * *Withdrawal & Budget* (`TC-WDR-01` s.d. `TC-WDR-07`): pengeluaran dari akun *Asset* ke akun *Expense*, keterkaitan dengan *budget*, pengeluaran tanpa *budget* (*non-budget*), melewati batas anggaran (*overspending*), dan skenario saldo kurang.
  * *Transfer* (`TC-TRF-01` s.d. `TC-TRF-05`): perpindahan saldo antar dua akun *Asset* milik sendiri tanpa mengubah *Net worth*, termasuk uji nominal desimal dan saldo kurang.
* **Validasi Input & Aturan Nilai:** penerapan teknik *Equivalence Partitioning* (EP) dan *Boundary Value Analysis* (BVA) pada nominal (`0`, negatif, nilai batas positif `0.01`, dan input `3` desimal `1000.555` terhadap aturan `2` desimal `IDR`), kolom wajib kosong, duplikasi nama akun, serta pemilihan akun sumber/tujuan yang sama.
* **Dashboard, Filter Periode & CRUD Transaksi (`TC-DSH-01` s.d. `TC-DSH-03`):** akurasi `Net worth`, `In + out this period`, dan `Left to spend` (sisa anggaran `Kebutuhan Bulanan` bulan Desember 2026), filter periode bulan (`December 2026` vs `November 2026`), serta ubah (*edit*) dan hapus (*delete*) transaksi beserta pembaruan saldo.
* **API Testing / REST API (`TC-API-01` s.d. `TC-API-07`):** autentikasi *Bearer Token* (`200` / `401`), verifikasi endpoint metadata (`/api/v1/about`), pembacaan data akun (`/api/v1/accounts?type=asset`), pembuatan transaksi positif dan validasi negatif (`POST /api/v1/transactions` — `200` / `422`), penanganan resource tidak ditemukan (`GET /api/v1/transactions/999999` — `404`), serta perbandingan input `3` desimal (`1000.555`) antara API dan UI.
* **SQL Validation / Database (`TC-SQL-01` s.d. `TC-SQL-03`):** verifikasi keseimbangan pasangan debit/kredit (*double-entry*), rekonsiliasi saldo akhir antar UI/API/PostgreSQL, dan realisasi anggaran langsung di PostgreSQL melalui `pgAdmin 4`.

### 2.2 Out-of-Scope (Tidak Diuji)
* Otomatisasi pengujian UI (*end-to-end framework* seperti Selenium/Playwright).
* *Load/stress/performance testing* dan *security penetration testing* mendalam.
* Fitur otomatis berbasis jadwal `cron` (seperti *recurring transactions* dan *auto-budget* otomatis), karena layanan `cron` tidak diaktifkan di lingkungan lokal.
* *Multi-currency* dan konversi kurs mata uang asing (*exchange rates*).
* Fitur tambahan di luar alur inti: *Piggy banks*, *Subscriptions*, *Automation rules*, dan *CSV import/export*.

---

## 3. Lingkungan & Alat Uji (Test Environment)

| Komponen | Spesifikasi |
| :--- | :--- |
| **Host OS & Runtime** | Windows (PowerShell, VS Code, Git) dengan Docker Desktop (WSL 2) |
| **Aplikasi (Web / API)** | Container `firefly_iii_core` — `http://localhost:8088` (mapping `127.0.0.1:8088:8080`). Tag image `fireflyiii/core:latest` pada saat *baseline* (`21–27 Des 2026`) merujuk ke **`v6.7.21`** |
| **Database** | Container `firefly_iii_db` (`postgres:16`) — `127.0.0.1:5433`, database `firefly`, user `firefly`, `81` tabel pada skema `public` |
| **Browser** | Chromium-based browser (Desktop) |
| **Test Case Management** | Workbook Excel (`Firefly_III_QA_Test_Design_and_Cases_v1.4.xlsx`) & ekspor CSV terstruktur di repositori |
| **API Testing Tool** | Postman (Collection: `Firefly III QA`; Environment lokal `Firefly Local QA` disimpan terpisah dan tidak diunggah) |
| **SQL Validation Tool** | pgAdmin 4 (Koneksi: `Firefly III Local`) |

*Catatan keamanan: seluruh file konfigurasi lokal (`.env`, `.db.env`), password database, file environment Postman, dan `Personal Access Token` disimpan terpisah di folder lokal di luar repositori dan tidak pernah diunggah ke GitHub.*

---

## 4. Konfigurasi Mata Uang & Data Awal (*Seed Data*)
* **Mata Uang Default:** Indonesian rupiah (`IDR`), simbol `Rp`, **`Decimal places` = `2`**.
* **Total Baseline `Net worth`:** `IDR 1,200,000.00` (per `2026-12-01`).
* **Total Baseline `Left to spend`:** `IDR 500,000.00` (Desember 2026).

| Jenis Data | Nama | Nilai / Batas Awal | Tanggal Saldo Awal | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| Asset Account | `Bank Simulasi` | `IDR 1,000,000.00` | `2026-12-01` | Rekening bank utama uji |
| Asset Account | `Dompet Tunai` | `IDR 200,000.00` | `2026-12-01` | Dompet kas uji |
| Expense Account | `Toko Harian` | `IDR 0.00` | — | Tujuan transaksi pengeluaran |
| Revenue Account | `Perusahaan Gaji Simulasi` | `IDR 0.00` | — | Sumber transaksi pemasukan |
| Budget | `Kebutuhan Bulanan` | `IDR 500,000.00` | — | Batas Desember 2026 (`No auto-budget`) |

*Catatan: dua akun bawaan hasil inisialisasi awal (`Bank Simulasi savings account` dan `Cash wallet`) bersaldo `IDR 0.00` dibiarkan tidak digunakan pada skenario aktif sehingga tidak memengaruhi total `Net worth`.*

---

## 5. Pendekatan & Teknik Pengujian
1. **Manual Functional Testing (UI):** pengujian alur autentikasi, alur bisnis utama (*happy path*), skenario negatif, CRUD transaksi, serta pembaruan status saldo dan anggaran pada *Dashboard*.
2. **Equivalence Partitioning (EP) & Boundary Value Analysis (BVA):** menguji kelas input valid dan tidak valid, terutama batas nilai nominal (`0`, negatif, `0.01`, `1000.555` yang melebihi `2` desimal `IDR`, tepat sama dengan batas *budget*, dan melebihi batas *budget*).
3. **API Testing (Postman):** memverifikasi HTTP *status code* (`200`/`201`/`401`/`404`/`422`), struktur JSON, dan pesan validasi error. *Assertion script* otomatis di koleksi Postman diterapkan pada 3 request awal (`About`, `TC-API-02 Unauthorized`, dan `Get Asset Accounts`), sedangkan 4 request lanjutan (`TC-API-04` s.d. `TC-API-07`) diverifikasi dari respons aktual dan tangkapan layar bukti uji.
4. **Cross-Layer Reconciliation (UI ↔ API ↔ SQL):** setiap transaksi kunci diverifikasi agar nilainya identik di antarmuka web, respons REST API, dan tabel PostgreSQL dengan prinsip *double-entry* yang seimbang.

---

## 6. Kriteria Masuk (*Entry Criteria*) & Kriteria Keluar (*Exit Criteria*)

### Entry Criteria (Terpenuhi per 21 Desember 2026)
* Container `firefly_iii_core` dan `firefly_iii_db` berjalan normal di Docker Desktop.
* Akun lokal terdaftar, mata uang default `IDR` (`Decimal places = 2`) aktif, dan seluruh *seed data* telah dibuat dengan `Net worth` awal `IDR 1,200,000.00`.
* Koneksi PostgreSQL port `5433` terverifikasi di pgAdmin 4 (`81` tabel terbaca).
* *Smoke test* API `GET /api/v1/about` dan `GET /api/v1/accounts?type=asset` di Postman mengembalikan status `200 OK`.

### Exit Criteria (Status akhir per 27 Desember 2026: Terpenuhi)
* Seluruh *test case* (`41` TC dari `14` skenario) telah dieksekusi dan didokumentasikan statusnya (`34` Pass, `7` Fail).
* Rekonsiliasi saldo akhir antar UI, API, dan PostgreSQL telah terverifikasi menggunakan kueri SQL (`Bank Simulasi` = `677,499.50`, `Dompet Tunai` = `267,500.51`, `Net worth` = `945,000.01`, anggaran terpakai = `525,000.00`).
* Bukti uji (*evidence*) manual, API, dan SQL tersimpan rapi di folder `05-evidence/` (`66` file bukti unik / `67` referensi tautan).
* Setiap temuan *defect* (`BUG-001` s.d. `BUG-006`) dicatat dengan langkah reproduksi jelas, tingkat keparahan, dan bukti pendukung di `bug-log.csv` serta workbook `v1.4`.
* Tidak ada kredensial sensitif (password, token, `.env`, atau environment Postman lokal) yang ikut tersimpan di repositori GitHub.

---

## 7. Manajemen Risiko & Mitigasi

| Risiko | Dampak | Mitigasi |
| :--- | :--- | :--- |
| Data uji saling tercampur sehingga saldo sulit direkonsiliasi | Perhitungan *expected result* meleset | Memberi awalan ID unik di deskripsi transaksi (misalnya `TC-DEP-xx`, `TC-WDR-xx`, `TC-TRF-xx`, `TC-DSH-xx`, `TC-API-xx`) dan mencatat saldo berjalan sebelum/sesudah tiap skenario |
| Nilai `firefly_token` atau kredensial `.db.env` ikut ter-*commit* ke GitHub | Kebocoran kredensial | Memisahkan folder Docker dari repositori portofolio, mengaktifkan `.gitignore`, memakai variabel bertipe `secret` di Postman (`"secret": true`), dan tidak mengekspor nilai token maupun file environment lokal ke GitHub |
| Fitur `auto-budget` tidak berjalan otomatis karena `cron` mati | Skenario *budget* tidak sesuai ekspektasi | Menetapkan mode `No auto-budget` dan mengatur batas anggaran secara manual untuk periode Desember 2026 |
| Perubahan perilaku input desimal antara UI dan API | Salah interpretasi sebagai *bug* | Mencatat perilaku keduanya secara objektif dan membandingkan terhadap spesifikasi `Decimal places = 2` pada `IDR` |

---

## 8. Klasifikasi *Severity* & Format Laporan *Defect*

| Severity | Kriteria |
| :--- | :--- |
| **Critical** | Sistem tidak bisa diakses, transaksi menghilangkan data, atau perhitungan *double-entry* rusak secara luas |
| **High** | Fitur inti gagal (gagal membuat deposit/withdrawal/transfer, saldo atau *budget* salah hitung, endpoint API gagal autentikasi padahal token valid) |
| **Medium** | Validasi input tidak akurat pada kasus tepi, pesan error membingungkan namun fitur masih berjalan dengan *workaround* |
| **Low** | Masalah visual ringan, ketidakkonsistenan teks/label minor tanpa dampak ke perhitungan data |

Setiap temuan *defect* dicatat dengan elemen wajib: **Defect ID**, **Title**, **Related Test Case ID**, **Environment & Version**, **Severity & Priority**, **Precondition**, **Steps to Reproduce**, **Actual Result**, **Expected Result**, **Evidence**, dan **Status**.

---

## 9. Hasil Akhir (*Deliverables*) & Struktur Repositori

```text
qa-firefly-finance-testing/
├── README.md                                          # Ringkasan proyek, hasil uji, dan panduan navigasi repo
├── 01-test-plan/
│   └── test-plan.md                                   # Dokumen rencana pengujian ini (v1.1)
├── 02-test-design-and-cases/
│   ├── Firefly_III_QA_Test_Design_and_Cases_v1.4.xlsx # Workbook utama (Overview, grafik, rumus, Traceability Matrix)
│   ├── test-scenarios.csv                             # 14 skenario uji
│   ├── test-cases.csv                                 # 41 test case lengkap dengan hasil aktual & tautan bukti
│   ├── bug-log.csv                                    # 6 defect (BUG-001 s.d. BUG-006)
│   └── traceability-matrix.csv                        # Pemetaan kebutuhan ke test case & bukti
├── 03-api-testing/
│   └── Firefly III QA.postman_collection.json         # Koleksi Postman bersih tanpa token/secret
├── 04-sql-validation/                                 # Kumpulan kueri rekonsiliasi PostgreSQL (.sql)
└── 05-evidence/
    ├── manual/                                        # Screenshot eksekusi UI & bukti temuan per modul
    ├── api/                                           # Screenshot respons Postman & Test Results
    └── sql/                                           # Screenshot Data Output pgAdmin 4
```

---

## 10. Riwayat Revisi

| Versi | Tanggal | Ringkasan Perubahan |
| :--- | :--- | :--- |
| `1.0` | 21 Desember 2026 | Versi awal *test plan* sebelum eksekusi penuh (lingkup dasar akun, transaksi, API, SQL, dan *seed data*). |
| `1.1` | 27 Desember 2026 | Penyelarasan penuh dengan hasil eksekusi & workbook `v1.4`: penambahan ruang lingkup `Authentication` (`TC-AUTH-01` s.d. `06`), validasi pembuatan akun (`TC-ACC-04`–`05`), `Dashboard & CRUD` (`TC-DSH-01` s.d. `03`), dan API `404` (`TC-API-06`); pembaruan contoh data (`1000.555` dan awalan ID aktual); penyesuaian cakupan *assertion script* & tipe variabel `secret` Postman; penghapusan path lokal pribadi; penambahan status akhir *Exit Criteria*; serta sinkronisasi daftar *deliverables* di §3 dan §9. |