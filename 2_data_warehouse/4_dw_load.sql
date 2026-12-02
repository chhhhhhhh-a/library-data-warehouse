-- =====================================================================
-- DW_insert.sql
-- Load DW  CA2DW2B2305  from OLTP  CA22B2305
-- Run AFTER DW_create.sql.
-- Load order: dimensions first, then FactLoan (FK dependencies).
-- =====================================================================

USE CA2DW2B2305;

-- ---------------------------------------------------------------------
-- 1) DimDate
-- Continuous day-level calendar covering all loan start dates
-- (data spans 2020..2025; range widened to be safe).
-- Recursive CTE needs a raised recursion limit.
-- ---------------------------------------------------------------------
SET SESSION cte_max_recursion_depth = 100000; -- Increase the recursion limit so the recursive CTE can generate all dates
                                              -- from 2020-01-01 to 2026-12-31
INSERT INTO DimDate
    (FullDate, DayOfMonth, DayName, DayOfWeekNum, IsWeekend,
     MonthNum, MonthName, Quarter, Year)
WITH RECURSIVE cal AS (                       -- Generates DATE from 2020-01-01 to 2026-12-31
    SELECT DATE('2020-01-01') AS d
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM cal WHERE d < '2026-12-31'
)
SELECT
    d,
    DAY(d), -- day no
    DAYNAME(d), -- day name
    DAYOFWEEK(d), -- 1=Sun ... 7=Sat
    CASE WHEN DAYOFWEEK(d) IN (1,7) THEN 1 ELSE 0 END,  -- Returns 1 if the day is Saturday (7) or Sunday (1), otherwise returns 0
    MONTH(d), -- month no 
    MONTHNAME(d), -- month name
    QUARTER(d), -- quarter no
    YEAR(d) -- year no
FROM cal;

-- ---------------------------------------------------------------------
-- 2) DimMember  (join tier table with member table to get the required dimension attributes)
-- ---------------------------------------------------------------------
INSERT INTO DimMember
    (MemberID, Name, Gender, DOB, Occupation, RegistrationDatetime,
     TierID, TierName, TierLevel, BorrowLimit)
SELECT
    m.MemberID, m.Name, m.Gender, m.DOB, m.Occupation, m.RegistrationDatetime,
    m.TierID, t.TierName, t.TierLevel, t.BorrowLimit
FROM CA22B2305.Member m
JOIN CA22B2305.MembershipTier t ON m.TierID = t.TierID;

-- ---------------------------------------------------------------------
-- 3) DimStaff (retrieving the data from the staff table in database)
-- ---------------------------------------------------------------------
INSERT INTO DimStaff
    (StaffID, Name, Gender, EmploymentType, StartDate, Department, DOB)
SELECT
    StaffID, Name, Gender, EmploymentType, StartDate, Department, DOB
FROM CA22B2305.Staff;

-- ---------------------------------------------------------------------
-- 4) DimBook  (BookCopy joined to Book MinTier name added from MembershipTier)
-- ---------------------------------------------------------------------
INSERT INTO DimBook
    (BookID, CopySeqNo, Title, Author, Genre, MinTierID, MinTierName, Status)
SELECT
    b.BookID, bc.CopySeqNo, b.Title, b.Author, b.Genre,
    b.MinTierID, t.TierName, bc.Status
FROM CA22B2305.BookCopy bc
JOIN CA22B2305.Book b            ON bc.BookID   = b.BookID
JOIN CA22B2305.MembershipTier t  ON b.MinTierID = t.TierID;

-- ---------------------------------------------------------------------
-- 5) FactLoan  (COMPLETED loans only: ReturnDatetime IS NOT NULL)
--    Surrogate keys resolved by joining each dimension on its business key.
--    LoanDurationDays = date-part gap between return and start.
--    DaysLate         = days past due date, else it will be 0 if not late.
-- ---------------------------------------------------------------------
INSERT INTO FactLoan
    (DateSK, MemberSK, StaffSK, BookSK, StartDate, LoanDurationDays, DaysLate)
SELECT
    d.DateSK,
    dm.MemberSK,
    ds.StaffSK,
    db.BookSK,
    DATE(l.StartDatetime),
    DATEDIFF(DATE(l.ReturnDatetime), DATE(l.StartDatetime))      AS LoanDurationDays,
    GREATEST(DATEDIFF(DATE(l.ReturnDatetime), l.DueDate), 0)     AS DaysLate -- greatest so that if it is not late it will store as zero
FROM CA22B2305.Loan l
-- Look up the surrogate key for each dimension by matching on its business key
JOIN DimDate   d  ON d.FullDate  = DATE(l.StartDatetime)  -- match loan start date to its DateSK
JOIN DimMember dm ON dm.MemberID = l.MemberID     -- match borrower to their MemberSK
JOIN DimStaff  ds ON ds.StaffID  = l.StaffID      -- match handling staff to their StaffSK
JOIN DimBook   db ON db.BookID   = l.BookID AND db.CopySeqNo = l.CopySeqNo  -- match exact copy (BookID+CopySeqNo) to its BookSK
WHERE l.ReturnDatetime IS NOT NULL;  -- primary focus(from the brief): books need to be borrowed and returned so we excluded not completed records
