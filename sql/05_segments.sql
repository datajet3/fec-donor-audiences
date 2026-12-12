-- 05_segments.sql
-- Builds donor_segments: scores every Democratic-aligned donor on
-- Recency, Frequency, and Monetary value (RFM), 1 (low) to 5 (high),
-- then turns the scores into plain-English segments.
-- Recency is measured from Oct 31, 2026: most ActBlue activity in this export
-- runs through late October, because November gifts had not all been reported yet.

CREATE OR REPLACE TABLE `fec_project.donor_segments` AS

WITH rfm AS (
  SELECT
    donor_key,
    DATE_DIFF(DATE '2026-10-31', dem_last_gift_date, DAY) AS days_since_last_gift,
    dem_gifts,
    dem_total,
    -- NTILE(5) splits donors into 5 equal-size groups.
    -- Recency is ordered DESC so the MOST recent donors get a 5.
    -- donor_key breaks ties (many donors share the same values), so the
    -- scores come out the same every time the query runs.
    NTILE(5) OVER (ORDER BY DATE_DIFF(DATE '2026-10-31', dem_last_gift_date, DAY) DESC, donor_key) AS r_score,
    NTILE(5) OVER (ORDER BY dem_gifts, donor_key) AS f_score,
    NTILE(5) OVER (ORDER BY dem_total, donor_key) AS m_score
  FROM `fec_project.donors`
  WHERE dem_gifts > 0
)

SELECT
  *,
  CASE
    WHEN r_score >= 4 AND f_score >= 4                 THEN '1. Champions'
    WHEN f_score >= 4                                  THEN '2. Loyal but cooling'
    WHEN r_score >= 4 AND f_score <= 2                 THEN '3. New or occasional'
    WHEN r_score <= 2 AND m_score >= 4                 THEN '4. High-value at risk'
    WHEN r_score <= 2                                  THEN '5. Lapsing'
    ELSE                                                    '6. Middle of the file'
  END AS segment
FROM rfm;


-- Check: size and value of each segment.
SELECT
  segment,
  COUNT(*)                              AS donors,
  ROUND(AVG(days_since_last_gift), 0)   AS avg_days_since_last_gift,
  ROUND(AVG(dem_gifts), 1)              AS avg_gifts,
  ROUND(AVG(dem_total), 2)              AS avg_total_given,
  ROUND(SUM(dem_total), 0)              AS segment_total_dollars
FROM `fec_project.donor_segments`
GROUP BY segment
ORDER BY segment;
