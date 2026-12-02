USE CA2DW2B2305;
 
-- =====================================================================
-- Analysis 1: Are there any trends or patterns in loan transactions over time by day of week? (Boon Kiat)
--
--  Weekly pattern -> Loans by day of week, all years combined into one row per day
--  (e.g. all Mondays across every year are added together)
-- =====================================================================

-- Day-of-week pattern, aggregated across all years
--     (DayOfWeekNum: 1=Sunday ... 7=Saturday)
SELECT
    d.DayOfWeekNum, -- 1-7, which day of the week
    d.DayName, -- day name, for readability
    COUNT(*)                            AS TotalLoans, -- how many loans on that weekday (all years combined)
    ROUND(AVG(f.LoanDurationDays), 2)   AS AvgLoanDurationDays,
    SUM(f.DaysLate > 0)                 AS LateLoans
FROM FactLoan f
JOIN DimDate d ON f.DateSK = d.DateSK -- link each loan to its calendar date
GROUP BY d.DayOfWeekNum, d.DayName -- one row per weekday, years merged together
ORDER BY d.DayOfWeekNum; -- Sun -> Sat order

-- =====================================================================
-- Analysis 2: Are there any outstanding members with significantly higher total loan duration? (Boon Kiat)
--
--   Step by step:
--   1) Add up each member's total transactions and total loan duration.
--   2) Calculate the average and standard deviation of total loan
--      duration across all members.
--   3) Show the names of top 20 members by total loan duration,
--      along with their transaction count and average days per loan, so we can see
--      whether their high total loan duration comes from borrowing often (TotalTransactions) or keeping books longer (AvgDaysPerLoan).
--
-- "outstanding" here is based on TOTAL LOAN DURATION (how many
-- days a member's books were out, added up), not TOTAL TRANSACTIONS (how many times they
-- borrowed).
-- =====================================================================
WITH MemberTotals AS ( -- step 1: totals per member
    SELECT
        dm.MemberID,
        dm.Name,
        dm.TierName,
        COUNT(*)                AS TotalTransactions,   -- how many loans this member made
        SUM(f.LoanDurationDays) AS TotalLoanDurationDays -- total days their books were out, added up
    FROM FactLoan f
    JOIN DimMember dm ON f.MemberSK = dm.MemberSK
    GROUP BY dm.MemberID, dm.Name, dm.TierName
),
Stats AS ( -- step 2: overall average + spread across all members
    SELECT
        AVG(TotalLoanDurationDays)    AS OverallAvg,
        STDDEV(TotalLoanDurationDays) AS OverallStd
    FROM MemberTotals
)
-- step 3: top 20 members by total loan duration, with transaction count
-- and average days per loan shown alongside
SELECT
    mt.Name,
    mt.TotalTransactions,
    mt.TotalLoanDurationDays,
    ROUND(mt.TotalLoanDurationDays / mt.TotalTransactions, 2) AS AvgDaysPerLoan
FROM MemberTotals mt -- one row per member, with their total loan duration
CROSS JOIN Stats s
ORDER BY mt.TotalLoanDurationDays DESC -- show highest total loan duration first
LIMIT 20; -- observe the top 20 members

-- =====================================================================
-- Analysis 3 : Do higher membership tiers borrow more often and return books more reliably? (Han Yu)
--
-- Inner query, one row per member: lets the tier averages be tested against
--   a single heavy borrower.
-- LoansPerMember, ShareOfMembersPct, ShareOfLoansPct: how often each tier borrows.
-- LoansPerMember_ExclBusiest: whether that holds once the busiest member is removed.
-- LateReturnPct: how often each tier returns late.
-- AvgDaysLateWhenLate: how badly, when it is late.
-- =====================================================================
SELECT
    TierName,
    TierLevel,                                      -- 1 = Basic ... 3 = Premium
    COUNT(*)                                        AS Members,
    SUM(Loans)                                      AS TotalLoans,
    ROUND(SUM(Loans) / COUNT(*), 1)                 AS LoansPerMember,
        -- normalised by tier size, or Basic wins for being the largest tier
    ROUND(100.0 * COUNT(*)   / (SELECT COUNT(*) FROM DimMember), 2) AS ShareOfMembersPct,
    ROUND(100.0 * SUM(Loans) / (SELECT COUNT(*) FROM FactLoan),  2) AS ShareOfLoansPct,
    ROUND((SUM(Loans) - MAX(Loans)) / (COUNT(*) - 1), 1) AS LoansPerMember_ExclBusiest,
        -- MAX(Loans) is the busiest member's total, so this is the average
        -- without them; if the ranking survives, the pattern is the tier's
    ROUND(100.0 * SUM(LateLoans) / SUM(Loans), 2)   AS LateReturnPct,
    ROUND(SUM(LateDays) / NULLIF(SUM(LateLoans), 0), 2) AS AvgDaysLateWhenLate
        -- averaged over late loans only, so the figure measures severity
FROM (
    -- one row per member, including members who have never borrowed
    SELECT
        m.MemberSK, m.TierName, m.TierLevel,
        COUNT(f.LoanSK)                                                      AS Loans,
        COALESCE(SUM(f.DaysLate > 0), 0)                                     AS LateLoans,
            -- (DaysLate > 0) gives 1 or 0, so SUM() counts the late loans
        COALESCE(SUM(CASE WHEN f.DaysLate > 0 THEN f.DaysLate ELSE 0 END), 0) AS LateDays
    FROM DimMember m
    LEFT JOIN FactLoan f ON f.MemberSK = m.MemberSK
        -- LEFT JOIN keeps members with no loans in the Members count;
        -- COUNT(f.LoanSK) ignores the NULL rows they produce
    GROUP BY m.MemberSK, m.TierName, m.TierLevel
) pm
GROUP BY TierName, TierLevel
ORDER BY TierLevel;


-- =====================================================================
-- Analysis 4 : Would the members now in Advanced and Premium still qualify
--           for their tier under the promotion rules? (Han Yu)
--
-- Subquery, one row per member over the last 3 years: supplies the late
--   returns and loans the rules are tested against.
-- LEFT JOIN DimMember to that subquery: keeps members who borrowed nothing.
-- WHERE TierLevel > 1: only promoted members are in scope, as every member
--   starts at Basic without applying.
-- FailsAgeRule, YoungestMember: members holding a tier they were never old
--   enough to be promoted to.
-- FailsLateRule, MaxLateReturnsLast3y: members over the 5 late return limit.
-- AvgLateReturnsLast3y and LateReturnPctLast3y: whether higher tiers return
--   worse, or only borrow more.
-- FailsEitherRule: how many members fail on at least one rule.
-- =====================================================================
SELECT
    m.TierName,
    m.TierLevel,                                                    -- 2 = Advanced, 3 = Premium
    COUNT(*)                                                        AS Members,
    SUM(TIMESTAMPDIFF(YEAR, m.DOB, '2025-12-31') < 16)              AS FailsAgeRule,
        -- age at the last loan date in the data; every member registered
        -- 2017-2019, so a member under 16 now was never 16 at application
    MIN(TIMESTAMPDIFF(YEAR, m.DOB, '2025-12-31'))                   AS YoungestMember,
    SUM(COALESCE(lt.LateLast3y, 0) > 5)                             AS FailsLateRule,
        -- COALESCE covers members with no loans in the window: 0 late, so they pass
    ROUND(AVG(COALESCE(lt.LateLast3y, 0)), 2)                       AS AvgLateReturnsLast3y,
    MAX(COALESCE(lt.LateLast3y, 0))                                 AS MaxLateReturnsLast3y,
    ROUND(100.0 * SUM(COALESCE(lt.LateLast3y, 0))
          / NULLIF(SUM(COALESCE(lt.LoansLast3y, 0)), 0), 2)         AS LateReturnPctLast3y,
        -- the same behaviour as a rate; the rule counts late returns, so a
        -- heavy borrower breaches it on volume alone
    SUM(TIMESTAMPDIFF(YEAR, m.DOB, '2025-12-31') < 16
        OR COALESCE(lt.LateLast3y, 0) > 5)                          AS FailsEitherRule
FROM DimMember m
LEFT JOIN (
    -- one row per member, covering the 3 years to the last loan in the data
    SELECT
        f.MemberSK,
        COUNT(*)                AS LoansLast3y,
        SUM(f.DaysLate > 0)     AS LateLast3y
            -- (DaysLate > 0) gives 1 or 0, so SUM() counts the late returns
    FROM FactLoan f
    JOIN DimDate d ON f.DateSK = d.DateSK
    WHERE d.FullDate >= '2023-01-01'
    GROUP BY f.MemberSK
) lt ON lt.MemberSK = m.MemberSK
WHERE m.TierLevel > 1
GROUP BY m.TierName, m.TierLevel
ORDER BY m.TierLevel;


-- =====================================================================
-- Analysis 5: Are any book genres more popular than others?(Cheng Hao)
-- Explanation of what it does:
-- FactLoan joined to DimBook: attaches each completed loan to the genre
--   of the book it belongs to.
-- GROUP BY Genre: collapses all loans down to one row per genre.
-- TotalLoans: COUNT(*) of completed loans in that genre. For example: the genre's
--   overall borrowing volume.
-- ORDER BY TotalLoans DESC: ranks genres from most to least borrowed, so
--   the most popular genre is immediately visible at the top.
-- =====================================================================
SELECT
    db.Genre,
    COUNT(*) AS TotalLoans
FROM FactLoan f
JOIN DimBook db ON f.BookSK = db.BookSK
GROUP BY db.Genre
ORDER BY TotalLoans DESC;

-- =====================================================================
-- Analysis 6: Which is the most-borrowed BOOK (title) within each genre?(Cheng Hao)
-- -- Explanation of what it does:
-- BookTotals, one row per book: sums a book's loans across ALL of its
--   physical copies
-- MIN(Title): required only because MySQL needs every non-grouped
--   column wrapped in an aggregate so every copy of a book shares the
--   same title, so MIN() safely returns that one true value.
-- Ranked, GenreRank: RANK() OVER (PARTITION BY Genre ...) resets the
--   ranking separately per genre, so books compete only within their
--   own genre, ordered by TotalLoans; ties share the same rank.
-- Final WHERE GenreRank <= 3: keeps only the top 3 books per genre.
-- ORDER BY Genre, GenreRank: groups each genre's top 3 together, in
--   rank order, rather than sorted purely by loan count.
-- Note: ties are preserved for example Children's 3rd place is a tie (2 books, both 62 loans), so it returns 4 rows instead of 3. 
-- considered forcing exactly 3 with ROW_NUMBER(), but that would pick a "winner" that could differ on every run
-- =====================================================================
WITH BookTotals AS (   -- temporary result set usable like a table within this query only due to the two Common table expressions
    SELECT
        db.Genre,
        db.BookID,
        MIN(db.Title)  AS Title,     -- non-grouped column needs an aggregate
        COUNT(*)       AS TotalLoans 
    FROM FactLoan f
    JOIN DimBook db ON f.BookSK = db.BookSK
    GROUP BY db.Genre, db.BookID
),
Ranked AS (
    SELECT
        Genre, BookID, Title, TotalLoans,
        RANK() OVER (PARTITION BY Genre ORDER BY TotalLoans DESC) AS GenreRank -- add a ranking system base on the TotalLoans in the same genre
    FROM BookTotals
)
SELECT Genre, BookID, Title, TotalLoans
FROM Ranked
WHERE GenreRank <= 3
ORDER BY Genre, GenreRank;