-- =====================================================================
-- Firefly III v6.7.21 — SQL Validation Queries (PostgreSQL / pgAdmin 4)
-- Database: firefly | Periode Uji: Desember 2026
-- =====================================================================

-- 1. TC-SQL-01a: Cek daftar tabel transaksi, akun, dan anggaran (22 tabel)
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (
    table_name LIKE '%transaction%'
    OR table_name LIKE '%account%'
    OR table_name LIKE '%budget%'
  )
ORDER BY table_name;


-- 2. TC-SQL-00: Cek nilai mentah transaksi 3 desimal (#11 Web UI & #27 API)
--    sekaligus konfirmasi keduanya sudah di-soft-delete (deleted_at terisi)
SELECT
    tj.id AS journal_id,
    tj.description,
    tt.type AS tx_type,
    a.name AS account_name,
    t.amount,
    tj.deleted_at AS journal_deleted_at,
    t.deleted_at AS tx_deleted_at
FROM transaction_journals tj
JOIN transaction_types tt ON tt.id = tj.transaction_type_id
JOIN transactions t ON t.transaction_journal_id = tj.id
JOIN accounts a ON a.id = t.account_id
WHERE tj.id IN (11, 27)
   OR tj.description LIKE '%TC-DEP-05%'
   OR tj.description LIKE '%TC-API-07%'
ORDER BY tj.id, t.amount;


-- 3. TC-SQL-01b: Cek keseimbangan uang keluar (-) & masuk (+) Desember 2026
--    Harapan: kolom selisih = 0 pada semua 11 transaksi aktif
SELECT
    tj.id AS id_transaksi,
    tj.date::date AS tanggal,
    tj.description AS deskripsi,
    MIN(t.amount) AS uang_keluar,
    MAX(t.amount) AS uang_masuk,
    SUM(t.amount) AS selisih
FROM transaction_journals tj
JOIN transactions t ON t.transaction_journal_id = tj.id
WHERE tj.deleted_at IS NULL
  AND t.deleted_at IS NULL
  AND tj.date >= DATE '2026-12-01'
  AND tj.date < DATE '2027-01-01'
GROUP BY tj.id, tj.date, tj.description
ORDER BY tj.id;


-- 4. TC-SQL-02a: Rekonsiliasi saldo akhir semua Asset Account
--    Harapan: Bank Simulasi = 677499.50, Dompet Tunai = 267500.51
SELECT
    a.id,
    a.name AS account_name,
    act.type AS account_type,
    COALESCE(SUM(t.amount), 0) AS saldo_db
FROM accounts a
JOIN account_types act ON act.id = a.account_type_id
LEFT JOIN (
    SELECT t.account_id, t.amount
    FROM transactions t
    JOIN transaction_journals tj ON tj.id = t.transaction_journal_id
    WHERE t.deleted_at IS NULL
      AND tj.deleted_at IS NULL
) t ON t.account_id = a.id
WHERE act.type = 'Asset account'
  AND a.deleted_at IS NULL
GROUP BY a.id, a.name, act.type
ORDER BY a.id;


-- 5. TC-SQL-02b: Cek transaksi API TC-API-04 Kopi (#26) & pastikan tidak ada
--    sisa transaksi aktif dengan lebih dari 2 angka desimal
SELECT
    tj.id AS journal_id,
    tj.description,
    a.name AS account_name,
    t.amount
FROM transaction_journals tj
JOIN transactions t ON t.transaction_journal_id = tj.id
JOIN accounts a ON a.id = t.account_id
WHERE tj.deleted_at IS NULL
  AND t.deleted_at IS NULL
  AND (
    tj.id = 26
    OR tj.description LIKE '%TC-API-04%'
    OR ABS(t.amount * 100 - ROUND(t.amount * 100)) > 0
  )
ORDER BY tj.id, t.amount;


-- 6. TC-SQL-03: Rekonsiliasi anggaran "Kebutuhan Bulanan" Desember 2026
--    Harapan: limit 500000, 3 transaksi, terpakai 525000, sisa -25000
SELECT
    b.name AS budget_name,
    bl.start_date,
    bl.end_date,
    bl.amount AS limit_anggaran,
    COUNT(DISTINCT exp.journal_id) AS jumlah_transaksi,
    COALESCE(SUM(exp.amount), 0) AS total_terpakai,
    bl.amount - COALESCE(SUM(exp.amount), 0) AS sisa_anggaran
FROM budgets b
JOIN budget_limits bl ON bl.budget_id = b.id
LEFT JOIN budget_transaction_journal btj ON btj.budget_id = b.id
LEFT JOIN (
    SELECT
        tj.id AS journal_id,
        tj.date,
        t.amount
    FROM transaction_journals tj
    JOIN transaction_types tt ON tt.id = tj.transaction_type_id
    JOIN transactions t ON t.transaction_journal_id = tj.id
    JOIN accounts a ON a.id = t.account_id
    JOIN account_types act ON act.id = a.account_type_id
    WHERE tj.deleted_at IS NULL
      AND t.deleted_at IS NULL
      AND tt.type = 'Withdrawal'
      AND act.type = 'Expense account'
) exp
    ON exp.journal_id = btj.transaction_journal_id
   AND exp.date >= bl.start_date
   AND exp.date < (bl.end_date + INTERVAL '1 day')
WHERE b.deleted_at IS NULL
  AND bl.start_date <= DATE '2026-12-31'
  AND bl.end_date >= DATE '2026-12-01'
GROUP BY b.id, b.name, bl.id, bl.start_date, bl.end_date, bl.amount
ORDER BY b.name;