/* ============================================================
   MAINE MEDICAID DRUG CLAIMS ANALYSIS (SQL version)
   Data source: CMS State Drug Utilization Data (SDUD),
   data.medicaid.gov — filtered to Maine, all 4 quarters of 2025
   Table: drug_utilization (54,793 rows, one per NDC/state/quarter)

   NOTE ON DATA QUALITY: CMS marks rows with "Suppression Used"
   = true when prescription/dollar counts are too low to report
   reliably (privacy protection). Those rows have NULL dollar and
   count fields, so every query filters WHERE "Suppression Used"
   = 0 to keep only the 23,612 usable rows before aggregating.
   ============================================================ */


-- ------------------------------------------------------------
-- Q1: Top 10 drugs by total Medicaid reimbursement, full year 2025
--     TRIM() strips the fixed-width trailing spaces CMS pads
--     product names with in the raw file.
-- ------------------------------------------------------------
SELECT
    TRIM("Product Name")                      AS drug,
    ROUND(SUM("Total Amount Reimbursed"), 2)  AS total_reimbursed,
    SUM("Number of Prescriptions")            AS total_prescriptions
FROM drug_utilization
WHERE "Suppression Used" = 0
GROUP BY TRIM("Product Name")
ORDER BY total_reimbursed DESC
LIMIT 10;

-- Result: Suboxone tops the list at $24.4M (94,187 Rx), narrowly
--         ahead of Humira Pen ($22.2M) and Vyvanse ($22.1M).


-- ------------------------------------------------------------
-- Q2: Annual totals — overall spend, Medicaid's share, and volume
-- ------------------------------------------------------------
SELECT
    ROUND(SUM("Total Amount Reimbursed"), 2)    AS total_spend,
    ROUND(SUM("Medicaid Amount Reimbursed"), 2) AS medicaid_share,
    SUM("Number of Prescriptions")              AS total_prescriptions
FROM drug_utilization
WHERE "Suppression Used" = 0;

-- Result: $535.5M total spend, $505.6M (94.4%) from Medicaid,
--         2.83M prescriptions filled across the year.


-- ------------------------------------------------------------
-- Q3: Cost concentration — specialty drugs vs. everything else
--     CTE (WITH clause) first rolls each product up to an annual
--     total, then the outer query buckets products by their
--     average cost per prescription.
-- ------------------------------------------------------------
WITH by_drug AS (
    SELECT
        TRIM("Product Name")           AS drug,
        SUM("Total Amount Reimbursed") AS total_reimbursed,
        SUM("Number of Prescriptions") AS total_rx
    FROM drug_utilization
    WHERE "Suppression Used" = 0
    GROUP BY TRIM("Product Name")
)
SELECT
    CASE WHEN total_reimbursed / total_rx > 5000
         THEN 'Specialty (>$5,000/Rx)'
         ELSE 'Other'
    END                          AS category,
    COUNT(*)                     AS num_products,
    SUM(total_rx)                AS total_prescriptions,
    ROUND(SUM(total_reimbursed), 2) AS total_spend
FROM by_drug
GROUP BY category;

-- Result: 94 specialty products (0.6% of all prescriptions) drove
--         $184.5M — 34.5% of total spend. The remaining 1,083
--         "everyday" products covered 99.4% of prescriptions but
--         only 65.5% of dollars.


-- ------------------------------------------------------------
-- Q4: Total spend by quarter (trend check)
-- ------------------------------------------------------------
SELECT
    Quarter,
    ROUND(SUM("Total Amount Reimbursed"), 2) AS total_spend
FROM drug_utilization
WHERE "Suppression Used" = 0
GROUP BY Quarter
ORDER BY Quarter;

-- Result: Q1 $97.3M, Q2 $154.4M, Q3 $139.0M, Q4 $144.7M —
--         Q1 runs noticeably lower, consistent with CMS's known
--         reporting-lag pattern for early-quarter SDUD submissions.
