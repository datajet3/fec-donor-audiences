# Brooklyn Donor Audiences: FEC Data in BigQuery

Cleaning, deduplicating, and segmenting 2026 federal contribution data from Brooklyn donors into audiences a digital fundraising program could use.

**Tools:** Google BigQuery (SQL) · FEC bulk and itemized contribution data

---

## The question

If a progressive fundraising firm onboarded a new client, which Brooklyn donors would be the strongest audiences to reach, and how would you find them in raw FEC data?

## The data

| Source | What it is | Rows |
|---|---|---|
| FEC individual contributions (Schedule A) | Every itemized 2026 contribution from donors listing Brooklyn, NY (Jan 1 – Nov 23, 2026) | 428,833 |
| FEC committee master (2025–26) | Every registered committee, with type and party | 21,196 |
| FEC candidate master (2025–26) | Every registered candidate, with party and office | 9,005 |

## What the raw data needed

`01_validate.sql` profiles the raw export before anything is changed:

| Check | Records |
|---|---|
| ActBlue earmarks: the real recipient is hidden in a memo field | 252,394 |
| ZIP+4 codes that need trimming to 5 digits | 110,812 |
| ActBlue tips (money to ActBlue itself, not a campaign) | 69,680 |
| Memo entries that would double count gifts | 5,232 |
| Refunds or zero-dollar entries | 1,519 |
| Non-individual contributors | 50 |

The biggest issue: **59% of records are ActBlue earmarks, reported by ActBlue rather than by the campaign that received the money.** The real recipient's committee ID only appears inside the memo text (`EARMARKED FOR ... (C00639591)`), so a naive analysis would credit most Democratic giving to "ActBlue."

## Method

| Step | File | What it does |
|---|---|---|
| 1 | `01_validate.sql` | Data quality checks on the raw export |
| 2 | `02_clean.sql` | Filters out non-gifts, standardizes names and ZIPs, extracts the true recipient from ActBlue memos with a regular expression, joins committee and candidate data for party and office, and removes duplicate reports of the same gift |
| 3 | `03_donors.sql` | Rolls 310K gifts up to one row per unique donor |
| 4 | `04_audiences.sql` | Builds three Democratic-aligned audiences |
| 5 | `05_segments.sql` | Scores donors on Recency, Frequency, and Monetary value (RFM) |
| 6 | `06_reports.sql` | Summary reports |

**Deduplication**, at two levels:
- **Gifts:** the same donation is often reported twice, once by ActBlue and once by the receiving campaign. Matching on donor, recipient, date, and amount removed **42,532 duplicate reports** (352,667 → 310,135).
- **Donors:** the same person appears under name variants (with and without middle initials, titles like MR or DR). A donor key of *last name + first name + ZIP* merged **42,167 name/ZIP variants into 41,518 unique donors.**

## Results

**Clean dataset:** 310,135 contributions from 41,518 Brooklyn donors, totaling $17.5M. Of that, 252,683 gifts ($10.5M) went to Democratic-aligned recipients.

### Audiences

| Audience | Definition | Donors | Avg. Dem giving per donor |
|---|---|---|---|
| Multi-candidate Dem donors | Gave to 2+ Democratic House or Senate candidates | 10,809 | $636 |
| Small-dollar repeat donors | 3+ Dem-aligned gifts, none $200 or more | 13,721 | $263 |
| Lapsed since June | Gave Jan–Jun 2026, nothing since July 1 | 15,207 | $184 |

**28,747 unique donors** fall into at least one audience.

### RFM segments (36,971 Democratic-aligned donors)

| Segment | Donors | Avg. gifts | Avg. total | Segment total |
|---|---|---|---|---|
| Champions | 10,019 | 19.4 | $572 | $5.7M |
| Loyal but cooling | 4,769 | 6.5 | $393 | $1.9M |
| New or occasional | 2,756 | 1.0 | $64 | $0.2M |
| High-value at risk | 3,312 | 1.2 | $535 | $1.8M |
| Lapsing | 9,253 | 1.2 | $25 | $0.2M |
| Middle of the file | 6,862 | 1.4 | $99 | $0.7M |

### Takeaways for a fundraising program

1. **Small gifts drive volume, large gifts drive dollars.** 66% of Democratic-aligned gifts were under $25, but gifts of $200+ (2.5% of gifts) brought in about half the dollars.
2. **Champions are 27% of donors and 55% of Democratic-aligned dollars.** Protecting this group comes first.
3. **"High-value at risk" is the best win-back target:** 3,312 donors averaging $535 who haven't given in about seven months.
4. **Brooklyn donors give nationally.** The top recipients by donor count were Senate races in Texas, Michigan, Georgia, Maine, and Alaska, not just New York candidates. That's the multi-candidate behavior that makes national acquisition programs work.
5. **Giving peaked in September 2026** (34,132 Dem-aligned gifts) ahead of the general election.

## Limitations

- **Itemized gifts only.** The FEC only requires itemization above $200 per year, but ActBlue itemizes nearly everything, so small-dollar Democratic giving is well covered.
- **WinRed (Republican) earmarks don't name the final recipient** in this export, so those gifts aren't assigned to a candidate.
- **Reporting lag.** Gifts from late October and November 2026 are incomplete, so recency is measured from October 31, 2026.
- **Name + ZIP matching** can split one person who moved, or merge two people with the same name in the same ZIP.

## Compliance note

Federal law (52 U.S.C. § 30111(a)(4)) prohibits using FEC contributor names and addresses to solicit contributions. **This project demonstrates methods only.** No donor-level data is published in this repository, and the audiences were never used for outreach.

## How it was built

Built in Google BigQuery. I used AI assistance (Claude) to draft and test queries, and reviewed the logic and results myself.
