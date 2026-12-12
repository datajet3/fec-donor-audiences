-- 03_donors.sql
-- Builds donors: ONE row per unique donor (deduplicated by donor_key),
-- summarizing their giving across every recipient in 2026.

CREATE OR REPLACE TABLE `fec_project.donors` AS

WITH latest_info AS (
  -- A donor's name, employer, and occupation can differ between filings.
  -- Use the most recent gift's details as the donor's current info.
  SELECT
    donor_key, donor_name, zip5, employer, occupation,
    ROW_NUMBER() OVER (PARTITION BY donor_key ORDER BY gift_date DESC, sub_id DESC) AS rn
  FROM `fec_project.contributions_clean`
)

SELECT
  c.donor_key,
  li.donor_name,
  li.zip5,
  li.employer,
  li.occupation,
  COUNT(*)                         AS total_gifts,
  ROUND(SUM(c.amount), 2)          AS total_given,
  ROUND(AVG(c.amount), 2)          AS avg_gift,
  MAX(c.amount)                    AS largest_gift,
  MIN(c.gift_date)                 AS first_gift_date,
  MAX(c.gift_date)                 AS last_gift_date,
  COUNT(DISTINCT c.recipient_id)   AS recipients_supported,

  -- Democratic-aligned giving only (used to build progressive audiences)
  COUNTIF(c.dem_aligned)                            AS dem_gifts,
  ROUND(SUM(IF(c.dem_aligned, c.amount, 0)), 2)     AS dem_total,
  MAX(IF(c.dem_aligned, c.amount, NULL))            AS dem_largest_gift,
  MAX(IF(c.dem_aligned, c.gift_date, NULL))         AS dem_last_gift_date,
  COUNT(DISTINCT IF(c.dem_aligned AND c.recipient_type IN ('H', 'S')
                    AND c.recipient_party IN ('DEM', 'DFL'),
                    c.recipient_id, NULL))          AS dem_candidates_supported
FROM `fec_project.contributions_clean` c
JOIN latest_info li
  ON li.donor_key = c.donor_key AND li.rn = 1
GROUP BY 1, 2, 3, 4, 5;


-- Check: total donors, and how much deduplication merged.
SELECT
  (SELECT COUNT(*) FROM `fec_project.donors`) AS unique_donors,
  (SELECT COUNT(DISTINCT CONCAT(donor_name, '|', zip5))
     FROM `fec_project.contributions_clean`)  AS name_zip_variants_before_merge;
