-- 04_audiences.sql
-- Builds audiences: three Democratic-aligned donor audiences a text fundraising
-- program could message. A donor can be in more than one audience.
-- (Demonstration only: FEC contributor data may not be used to solicit donations.)

CREATE OR REPLACE TABLE `fec_project.audiences` AS

-- Audience 1: Multi-candidate Democratic donors.
-- Gave to 2+ different Democratic House or Senate candidates.
-- Why: they give to candidates they don't already know, so they are the
-- most likely to respond to a NEW client's ask.
SELECT donor_key, 'Multi-candidate Dem donors' AS audience
FROM `fec_project.donors`
WHERE dem_candidates_supported >= 2

UNION ALL

-- Audience 2: Small-dollar repeat donors.
-- 3+ Democratic-aligned gifts, none of them $200 or more.
-- Why: frequent small givers are the core of text and email programs;
-- they respond often and are far from contribution limits.
SELECT donor_key, 'Small-dollar repeat donors'
FROM `fec_project.donors`
WHERE dem_gifts >= 3
  AND dem_largest_gift < 200

UNION ALL

-- Audience 3: Lapsed since the summer.
-- Gave Democratic-aligned money in January-June 2026, but nothing since July 1.
-- Why: proven donors who went quiet are cheaper to win back than new donors.
SELECT donor_key, 'Lapsed since June'
FROM `fec_project.donors`
WHERE dem_gifts >= 1
  AND dem_last_gift_date < DATE '2026-07-01';


-- Check: size and giving profile of each audience.
SELECT
  a.audience,
  COUNT(*)                     AS donors,
  ROUND(AVG(d.dem_total), 2)   AS avg_dem_total_per_donor,
  ROUND(AVG(d.dem_gifts), 1)   AS avg_dem_gifts_per_donor
FROM `fec_project.audiences` a
JOIN `fec_project.donors` d USING (donor_key)
GROUP BY a.audience
ORDER BY donors DESC;
