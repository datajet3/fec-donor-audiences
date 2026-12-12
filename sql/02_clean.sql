-- 02_clean.sql
-- Builds contributions_clean: one row per real contribution from an individual,
-- with standardized names and ZIPs, the TRUE recipient (ActBlue earmarks resolved),
-- and the recipient's type and party attached.

CREATE OR REPLACE TABLE `fec_project.contributions_clean` AS

WITH base AS (
  SELECT
    sub_id,
    contribution_receipt_date AS gift_date,
    contribution_receipt_amount AS amount,

    -- Standardize names: uppercase, strip punctuation except the comma, collapse extra spaces.
    -- "Blair,  Susannah M." -> "BLAIR, SUSANNAH M"
    TRIM(REGEXP_REPLACE(
           REGEXP_REPLACE(UPPER(contributor_name), r'[^A-Z, ]', ''),
           r' +', ' ')) AS donor_name,

    -- ZIP+4 (112012817) -> 5-digit ZIP (11201)
    SUBSTR(contributor_zip, 1, 5) AS zip5,

    UPPER(TRIM(contributor_employer))   AS employer,
    UPPER(TRIM(contributor_occupation)) AS occupation,

    -- Gifts made through ActBlue are reported by ActBlue, with the real
    -- recipient's committee ID inside memo_text: "EARMARKED FOR X (C00639591)".
    -- Pull that ID out so each gift is credited to the campaign that got it.
    CASE
      WHEN committee_id = 'C00401224' AND STARTS_WITH(memo_text, 'EARMARKED FOR')
        THEN REGEXP_EXTRACT(memo_text, r'\((C[0-9]{8})\)')
      ELSE committee_id
    END AS recipient_id,

    committee_id AS reported_by_id
  FROM `fec_project.contributions`
  WHERE entity_type = 'IND'                         -- individuals only
    AND (memo_code IS NULL OR memo_code != 'X')     -- drop memo entries (double counting)
    AND contribution_receipt_amount > 0             -- drop refunds
    AND contributor_name IS NOT NULL
    AND LENGTH(contributor_zip) >= 5
    AND NOT (committee_id = 'C00401224'             -- drop ActBlue tips
             AND COALESCE(memo_text, '') = 'CONTRIBUTION TO ACTBLUE')
),

keyed AS (
  SELECT
    *,
    -- Donor key: LAST NAME | FIRST NAME (first word only) | ZIP.
    -- Using only the first word of the first name merges "SMITH, JANE" and
    -- "SMITH, JANE M" into one person, a common duplicate in FEC data.
    CONCAT(
      TRIM(REGEXP_EXTRACT(donor_name, r'^([^,]+)')), '|',
      COALESCE(REGEXP_EXTRACT(donor_name, r', *([A-Z]+)'), ''), '|',
      zip5
    ) AS donor_key
  FROM base
),

deduped AS (
  SELECT
    *,
    -- Number duplicate reports of the same gift: same donor, same recipient,
    -- same day, same amount. Row 1 is kept, the rest are dropped below.
    ROW_NUMBER() OVER (
      PARTITION BY donor_key, recipient_id, gift_date, amount
      ORDER BY sub_id
    ) AS dup_rank
  FROM keyed
)

SELECT
  d.sub_id, d.gift_date, d.amount, d.donor_key, d.donor_name, d.zip5,
  d.employer, d.occupation, d.recipient_id, d.reported_by_id,
  cm.cmte_nm AS recipient_name,
  cm.cmte_tp AS recipient_type,     -- H = House, S = Senate, P = President, Y = party, etc.
  COALESCE(cm.cmte_pty_affiliation, cn.cand_pty_affiliation) AS recipient_party,

  -- Democratic-aligned = recipient is a DEM committee/candidate, OR the gift was
  -- earmarked through ActBlue (which only processes Democratic and progressive groups).
  (COALESCE(cm.cmte_pty_affiliation, cn.cand_pty_affiliation) IN ('DEM', 'DFL')
     OR d.reported_by_id = 'C00401224') AS dem_aligned
FROM deduped d
LEFT JOIN `fec_project.committees` cm ON cm.cmte_id = d.recipient_id
LEFT JOIN `fec_project.candidates` cn ON cn.cand_id = cm.cand_id
WHERE d.dup_rank = 1;


-- Check: how many records survived cleaning, and how many donors that is.
SELECT
  COUNT(*)                        AS clean_contributions,
  COUNT(DISTINCT donor_key)       AS unique_donors,
  ROUND(SUM(amount), 0)           AS total_dollars,
  COUNTIF(recipient_name IS NULL) AS gifts_with_unmatched_recipient
FROM `fec_project.contributions_clean`;
