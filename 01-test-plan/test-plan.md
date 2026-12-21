# Test Plan — Firefly III Personal Finance & Double-Entry Testing

| Informasi | Detail |
| :--- | :--- |
| **System Under Test (SUT)** | Firefly III `v6.7.21` (Docker image `fireflyiii/core:latest`) |
| **Domain** | Personal Finance / Double-Entry Accounting Simulation |
| **Disusun oleh** | Jaenal Arifin |
| **Versi Dokumen** | 1.0 |
| **Tanggal** | 21 Desember 2026 |
| **Periode Data Uji** | Desember 2026 (`2026-12-01` s.d. `2026-12-31`) |

---

## 1. Tujuan Pengujian
Dokumen ini menetapkan ruang lingkup, pendekatan, lingkungan uji, data awal, kriteria kelulusan, dan standar pelaporan *defect* untuk pengujian fungsional, API, dan validasi basis data pada aplikasi **Firefly III `v6.7.21`**. Fokus utama pengujian adalah memastikan konsistensi perhitungan akuntansi *double-entry*, ketepatan nominal dan aturan desimal mata uang Rupiah (`IDR`), pengelolaan anggaran (*budget*), serta kesesuaian data di antara tiga lapisan: **UI → REST API → Database PostgreSQL**.

---

## 2. Ruang Lingkup Pengujian

### 2.1 In-Scope (Diuji)
* **Manajemen Akun & Saldo Awal:** pengecekan tampilan dan konsistensi saldo akun *Asset*, *Expense*, dan *Revenue* terhadap data awal.
* **Transaksi Keuangan Inti:**
  * *Deposit* (pemasukan dari akun *Revenue* ke akun *Asset*).
  * *Withdrawal* (pengeluaran dari akun *Asset* ke akun *Expense*, termasuk keterkaitan dengan *budget*).
  * *Transfer* (perpindahan saldo antar dua akun *Asset* milik sendiri tanpa mengubah *Net worth*).
* **Validasi Input & Aturan Nilai:** penerapan teknik *Equivalence Partitioning* (EP) dan *Boundary Value Analysis* (BVA) pada nominal (`0`, negatif, nilai batas positif, dan aturan `2` desimal IDR), kolom wajib kosong, serta pemilihan akun sumber/tujuan yang sama.
* **Perhitungan Dashboard & Budget:** akurasi `Net worth`, `In + out this period`, dan `Left to spend` (sisa anggaran `Kebutuhan Bulanan` bulan Desember 2026), termasuk skenario pengeluaran melewati batas anggaran (*overspending*).
* **API Testing (REST API):** autentikasi *Bearer Token*, verifikasi endpoint metadata (`/api/v1/about`), pembacaan data akun (`/api/v1/accounts`), serta pengujian transaksi positif dan negatif menggunakan Postman.
* **SQL Validation (Database):** rekonsiliasi data transaksi *double-entry*, perubahan saldo akun, dan realisasi anggaran langsung di PostgreSQL melalui `pgAdmin 4`.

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
| **Aplikasi (Web / API)** | Container `firefly_iii_core` — `http://localhost:8088` (mapping `127.0.0.1:8088:8080`) |
| **Database** | Container `firefly_iii_db` (`postgres:16`) — `127.0.0.1:5433`, database `firefly`, user `firefly`, `81` tabel pada skema `public` |
| **Browser** | Chromium-based browser (Desktop) |
| **Test Case Management** | Google Sheets (tautan *Viewer*) & ekspor arsip CSV/XLSX di repositori |
| **API Testing Tool** | Postman (Environment: `Firefly Local QA`, Collection: `Firefly III QA`) |
| **SQL Validation Tool** | pgAdmin 4 (Koneksi: `Firefly III Local`) |

*Catatan keamanan: seluruh file konfigurasi lokal (`.env`, `.db.env`), password database, dan `Personal Access Token` disimpan terpisah di luar repositori (`D:\firefly-iii-local`) dan tidak pernah diunggah ke GitHub.*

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
1. **Manual Functional Testing (UI):** pengujian alur bisnis utama (*happy path*), skenario negatif, serta pembaruan status saldo dan anggaran pada *Dashboard*.
2. **Equivalence Partitioning (EP) & Boundary Value Analysis (BVA):** menguji kelas input valid dan tidak valid, terutama batas nilai nominal (`0`, negatif, `0.01`, `0.001` melebihi `2` desimal IDR, tepat sama dengan batas *budget*, dan melebihi batas *budget*).
3. **API Testing (Postman):** memverifikasi HTTP *status code* (`200`/`201`/`401`/`422`), struktur JSON, dan pesan validasi error melalui *assertion script*.
4. **Cross-Layer Reconciliation (UI ↔ API ↔ SQL):** setiap transaksi kunci diverifikasi agar nilainya identik di antarmuka web, respons REST API, dan tabel PostgreSQL dengan prinsip *double-entry* yang seimbang.

---

## 6. Kriteria Masuk (*Entry Criteria*) & Kriteria Keluar (*Exit Criteria*)

### Entry Criteria (Terpenuhi per 21 Desember 2026)
* Container `firefly_iii_core` dan `firefly_iii_db` berjalan normal di Docker Desktop.
* Akun lokal terdaftar, mata uang default `IDR` (`Decimal places = 2`) aktif, dan seluruh *seed data* telah dibuat dengan `Net worth` awal `IDR 1,200,000.00`.
* Koneksi PostgreSQL port `5433` terverifikasi di pgAdmin 4 (`81` tabel terbaca).
* *Smoke test* API `GET /api/v1/about` dan `GET /api/v1/accounts?type=asset` di Postman mengembalikan status `200 OK`.

### Exit Criteria
* Seluruh *test case* prioritas tinggi (Critical/High) pada lembar uji telah dieksekusi dan didokumentasikan statusnya (*Pass/Fail/Blocked*).
* Rekonsiliasi saldo akhir antar UI, API, dan PostgreSQL telah terverifikasi menggunakan kueri SQL.
* Bukti uji (*evidence*) manual, API, dan SQL tersimpan rapi di folder `05-evidence`.
* Setiap temuan *defect* (jika ada) dicatat dengan langkah reproduksi jelas, tingkat keparahan, dan bukti pendukung.
* Tidak ada kredensial sensitif (password, token, `.env`) yang ikut tersimpan di repositori GitHub.

---

## 7. Manajemen Risiko & Mitigasi

| Risiko | Dampak | Mitigasi |
| :--- | :--- | :--- |
| Data uji saling tercampur sehingga saldo sulit direkonsiliasi | Perhitungan *expected result* meleset | Memberi awalan ID unik di deskripsi transaksi (misalnya `TC-TX-01`) dan mencatat saldo berjalan sebelum/sesudah tiap skenario |
| Nilai `firefly_token` atau kredensial `.db.env` ikut ter-*commit* ke GitHub | Kebocoran kredensial | Memisahkan folder Docker dari repositori portofolio, mengaktifkan `.gitignore`, mengaktifkan status `Secure` di Postman, dan mengosongkan nilai token sebelum ekspor JSON |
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
├── README.md                        # Ringkasan proyek, hasil uji, dan tautan Google Sheets
├── 01-test-plan/
│   └── test-plan.md                 # Dokumen rencana pengujian ini
├── 02-test-design-and-cases/        # Arsip ekspor test case (CSV/XLSX) & bug log
├── 03-api-testing/                  # Export Postman Collection & Environment bersih
├── 04-sql-validation/               # Kumpulan kueri rekonsiliasi PostgreSQL (.sql)
└── 05-evidence/
    ├── manual/                      # Screenshot eksekusi UI & bukti temuan
    ├── api/                         # Screenshot respons Postman & test results
    └── sql/                         # Screenshot Data Output pgAdmin 4
```