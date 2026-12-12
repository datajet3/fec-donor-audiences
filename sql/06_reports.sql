-- 06_reports.sql
-- Summary reports for the README. Run each query on its own
-- (highlight it, then click Run) and screenshot the results.

-- Report A: Brooklyn giving by month, Democratic-aligned vs. other.
SELECT
  FORMAT_DATE('%Y-%m', gift_date)                AS month,
  COUNTIF(dem_aligned)                           AS dem_gifts,
  ROUND(SUM(IF(dem_aligned, amount, 0)), 0)      AS dem_dollars,
  COUNTIF(NOT dem_aligned)                       AS other_gifts,
  ROUND(SUM(IF(NOT dem_aligned, amount, 0)), 0)  AS other_dollars
FROM `fec_project.contributions_clean`
GROUP BY month
ORDER BY month;

-- Report B: Top 15 recipients by number of Brooklyn donors.
SELECT
  recipient_name,
  recipient_type,
  recipient_party,
  COUNT(DISTINCT donor_key)  AS brooklyn_donors,
  COUNT(*)                   AS gifts,
  ROUND(SUM(amount), 0)      AS dollars
FROM `fec_project.contributions_clean`
WHERE recipient_name IS NOT NULL
  AND recipient_id != 'C00694323'   -- WinRed: the final recipient isn't in this data
GROUP BY 1, 2, 3
ORDER BY brooklyn_donors DESC
LIMIT 15;

-- Report C: Gift size distribution (Democratic-aligned gifts).
SELECT
  CASE
    WHEN amount < 25   THEN '1. Under $25'
    WHEN amount < 100  THEN '2. $25-$99'
    WHEN amount < 200  THEN '3. $100-$199'
    WHEN amount < 1000 THEN '4. $200-$999'
    ELSE                    '5. $1,000+'
  END                                   AS gift_size,
  COUNT(*)                              AS gifts,
  ROUND(SUM(amount), 0)                 AS dollars,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_gifts
FROM `fec_project.contributions_clean`
WHERE dem_aligned
GROUP BY gift_size
ORDER BY gift_size;

-- Report D: Top 10 Brooklyn ZIP codes by Democratic-aligned donors.
SELECT
  zip5,
  COUNT(*)                     AS dem_donors,
  ROUND(SUM(dem_total), 0)     AS dem_dollars,
  ROUND(AVG(dem_total), 2)     AS avg_per_donor
FROM `fec_project.donors`
WHERE dem_gifts > 0
GROUP BY zip5
ORDER BY dem_donors DESC
LIMIT 10;
