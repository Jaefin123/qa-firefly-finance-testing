# QA Portfolio — Firefly III Personal Finance & Double-Entry Testing

Portofolio pengujian perangkat lunak *end-to-end* pada **Firefly III `v6.7.21`** (simulasi akuntansi *double-entry* berbasis mata uang `IDR` dengan `2` desimal). Fokus proyek ini adalah memastikan alur autentikasi dasar, validasi input, perhitungan saldo & anggaran (*budget*), serta konsistensi data lintas tiga lapisan: **UI → REST API → Database PostgreSQL**.

* **SUT:** Firefly III `v6.7.21` (Docker, PHP `8.6.1`, OS `Linux`, PostgreSQL `16`)
* **Periode Uji:** Desember 2026 (`2026-12-01` s.d. `2026-12-31`, termasuk cek filter `November 2026`)
* **Penyusun:** Jaenal Arifin

---

## Ringkasan Hasil Pengujian

| Metrik | Nilai |
| :--- | :--- |
| Total Skenario Uji | **14 skenario** |
| Total Test Case | **41 TC** (`31` UI, `7` API, `3` SQL) |
| Status Eksekusi | **34 Pass** / **7 Fail** |
| Pass Rate | **82.9%** (`UI`: `80.6%` · `API`: `85.7%` · `SQL`: `100.0%`) |
| Defect Tercatat | **6 bug** (`BUG-001` s.d. `BUG-006`, seluruhnya `Medium`, status `Open`) |
| Bukti Uji (*Evidence*) | **66 file screenshot unik** (`67` referensi tautan) |

### Hasil per Modul

| Modul | Layer | Total | Pass | Fail | Pass Rate |
| :--- | :--- | :---: | :---: | :---: | :---: |
| Authentication | UI | 6 | 4 | 2 | 66.7% |
| Account & Baseline | UI | 5 | 5 | 0 | 100.0% |
| Deposit | UI | 5 | 3 | 2 | 60.0% |
| Withdrawal & Budget | UI | 7 | 6 | 1 | 85.7% |
| Transfer | UI | 5 | 4 | 1 | 80.0% |
| Dashboard & CRUD | UI | 3 | 3 | 0 | 100.0% |
| API Testing | API | 7 | 6 | 1 | 85.7% |
| SQL Validation | SQL | 3 | 3 | 0 | 100.0% |

---

## Rekonsiliasi Akhir Lintas Lapisan (UI ↔ API ↔ SQL)

Seluruh transaksi aktif Desember 2026 terverifikasi memiliki pasangan debit/kredit seimbang (selisih `0.000000000000` di PostgreSQL).

| Indikator | Baseline (`2026-12-01`) | Saldo Akhir (`UI` / `API` / `SQL`) |
| :--- | :---: | :---: |
| `Bank Simulasi` (Asset) | `Rp 1,000,000.00` | `Rp 677,499.50` |
| `Dompet Tunai` (Asset) | `Rp 200,000.00` | `Rp 267,500.51` |
| **Total `Net worth`** | **`Rp 1,200,000.00`** | **`Rp 945,000.01`** *(tampilan kartu Dashboard membulatkan ke `IDR 945,000`)* |
| Anggaran `Kebutuhan Bulanan` (Limit `Rp 500,000.00`) | Sisa `Rp 500,000.00` | Terpakai **`Rp 525,000.00`** · Sisa **`-Rp 25,000.00`** |

*(Transaksi non-budget `TC-WDR-04` dan `TC-API-04` terkonfirmasi tidak ikut dihitung ke pemakaian anggaran. Dua akun bawaan inisialisasi `Bank Simulasi savings account` dan `Cash wallet` tetap bersaldo `0.00`.)*

---

## Daftar Temuan Bug (`BUG-001` s.d. `BUG-006`)

| Defect ID | Layer / Komponen | Severity / Priority | Related TC | Ringkasan Temuan | Status |
| :--- | :--- | :---: | :--- | :--- | :---: |
| `BUG-001` | UI / Auth | Medium / Low | `TC-AUTH-04` | Halaman akun keuangan masih tampil dari cache browser saat menekan tombol *Back* setelah *logout* | Open |
| `BUG-002` | UI / Auth | Medium / Medium | `TC-AUTH-05` | Pembatasan login gagal memicu error server `500` dan membocorkan lokasi file internal | Open |
| `BUG-003` | UI / Deposit | Medium / Medium | `TC-DEP-04` | Form Deposit menerima nominal negatif (`-50000`) dan menyimpannya sebagai `Rp 50,000.00` | Open |
| `BUG-004` | UI / Withdrawal | Medium / Medium | `TC-WDR-06` | Form Withdrawal menerima nominal negatif (`-10000`) dan menyimpannya sebagai `-Rp 10,000.00` | Open |
| `BUG-005` | UI / Transfer | Medium / Medium | `TC-TRF-04` | Form Transfer menerima nominal negatif (`-25000`) dan menyimpannya sebagai `Rp 25,000.00` | Open |
| `BUG-006` | UI & API / Currency | Medium / Medium | `TC-DEP-05`, `TC-API-07` | UI dan API menyimpan `3` desimal (`1000.555`) untuk `IDR`, memicu selisih tampilan `Rp 0.01` | Open |

Detail langkah reproduksi, hasil aktual vs ekspektasi, dan tautan bukti lengkap tersedia di [`bug-log.csv`](./02-test-design-and-cases/bug-log.csv).

---

## Struktur Repositori & Navigasi

| Folder / File | Isi |
| :--- | :--- |
| [`01-test-plan/test-plan.md`](./01-test-plan/test-plan.md) | Test Plan `v1.1` (tujuan, ruang lingkup, environment, *seed data*, EP/BVA, risiko, *entry/exit criteria*) |
| [`02-test-design-and-cases/Firefly_III_QA_Test_Design_and_Cases_v1.4.xlsx`](./02-test-design-and-cases/Firefly_III_QA_Test_Design_and_Cases_v1.4.xlsx) | Workbook utama (`Overview`, grafik, rumus otomatis, *Traceability Matrix*, hyperlink aktif) |
| [`02-test-design-and-cases/test-scenarios.csv`](./02-test-design-and-cases/test-scenarios.csv) | 14 skenario pengujian (bisa dibaca langsung di browser GitHub) |
| [`02-test-design-and-cases/test-cases.csv`](./02-test-design-and-cases/test-cases.csv) | 41 test case lengkap dengan hasil aktual & tautan bukti |
| [`02-test-design-and-cases/bug-log.csv`](./02-test-design-and-cases/bug-log.csv) | 6 laporan defect (`BUG-001` s.d. `BUG-006`) |
| [`02-test-design-and-cases/traceability-matrix.csv`](./02-test-design-and-cases/traceability-matrix.csv) | Pemetaan kebutuhan (`REQ-01` s.d. `REQ-08`) ke test case & bukti |
| [`03-api-testing/Firefly III QA.postman_collection.json`](./03-api-testing/Firefly%20III%20QA.postman_collection.json) | Koleksi Postman bersih tanpa token/secret (`200`, `401`, `404`, `422`) |
| [`04-sql-validation/firefly_sql_validation.sql`](./04-sql-validation/firefly_sql_validation.sql) | Kueri rekonsiliasi *double-entry*, saldo akhir, desimal, & anggaran di PostgreSQL |
| [`05-evidence/`](./05-evidence/) | 66 screenshot bukti (`manual/`, `api/`, `sql/`) |

> **Catatan Keamanan:** Seluruh file konfigurasi lokal (`.env`, `.db.env`), kata sandi database, file environment Postman lokal (`*.postman_environment.json`), dan `Personal Access Token` disimpan terpisah di luar repositori dan tidak pernah diunggah ke GitHub.

---

## Metode & Alat Uji
* **Teknik Uji:** Manual Functional Testing, *Equivalence Partitioning* (EP), *Boundary Value Analysis* (BVA), API Testing (`REST`), dan *Cross-Layer Reconciliation* (`UI → API → SQL`).
* **Tools:** Docker Desktop (WSL 2), Postman, PostgreSQL `16` & pgAdmin `4`, Excel / CSV, Git & GitHub.
* **Ruang Lingkup Terbatas (Out-of-Scope):** Otomatisasi UI (Selenium/Playwright), *load/performance testing*, fitur berbasis jadwal `cron` (*recurring transactions* & *auto-budget*), *multi-currency*, dan fitur tambahan (*piggy banks*, *subscriptions*, *CSV import/export*). Pada koleksi Postman, *assertion script* otomatis saat ini diterapkan pada `3` request awal, sedangkan `4` request lanjutan diverifikasi lewat respons aktual dan tangkapan layar.

---

*Dipersiapkan oleh **Jaenal Arifin** — [GitHub](https://github.com/Jaefin123) · [LinkedIn](https://www.linkedin.com/in/jaenal-arifin-3a97382b0/) · [Portfolio](https://jaefin123.github.io/Portofolio/)*