-- 01_validate.sql
-- Data quality checks on the raw FEC export BEFORE cleaning.
-- Each row of the output is one check: what it looks for and how many records it finds.
-- These counts decide what 02_clean.sql filters out.

SELECT 'Total raw records' AS check_name,
       COUNT(*) AS records
FROM `fec_project.contributions`

UNION ALL
SELECT 'Not from an individual (orgs, PACs, committees)',
       COUNTIF(entity_type != 'IND')
FROM `fec_project.contributions`

UNION ALL
SELECT 'Memo entries (X) - informational, would double count',
       COUNTIF(memo_code = 'X')
FROM `fec_project.contributions`

UNION ALL
SELECT 'Refunds or zero amounts (amount <= 0)',
       COUNTIF(contribution_receipt_amount <= 0)
FROM `fec_project.contributions`

UNION ALL
SELECT 'ActBlue tips (gift to ActBlue itself, not a campaign)',
       COUNTIF(committee_id = 'C00401224' AND memo_text = 'CONTRIBUTION TO ACTBLUE')
FROM `fec_project.contributions`

UNION ALL
SELECT 'ActBlue earmarks (final recipient is in memo_text)',
       COUNTIF(committee_id = 'C00401224' AND STARTS_WITH(memo_text, 'EARMARKED FOR'))
FROM `fec_project.contributions`

UNION ALL
SELECT 'Missing contributor name',
       COUNTIF(contributor_name IS NULL OR TRIM(contributor_name) = '')
FROM `fec_project.contributions`

UNION ALL
SELECT 'Missing or short ZIP code',
       COUNTIF(contributor_zip IS NULL OR LENGTH(contributor_zip) < 5)
FROM `fec_project.contributions`

UNION ALL
SELECT 'ZIP+4 format (9 digits) - needs trimming to 5',
       COUNTIF(LENGTH(contributor_zip) = 9)
FROM `fec_project.contributions`

UNION ALL
SELECT 'Duplicate transaction IDs (sub_id)',
       COUNT(*) - COUNT(DISTINCT sub_id)
FROM `fec_project.contributions`;
