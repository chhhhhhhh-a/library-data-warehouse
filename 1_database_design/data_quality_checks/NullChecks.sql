-- Only Occupation should have NULLs in Member
SELECT 
    SUM(CASE WHEN MemberID IS NULL THEN 1 ELSE 0 END)           AS MemberID_nulls,
    SUM(CASE WHEN FullName IS NULL THEN 1 ELSE 0 END)           AS FullName_nulls,
    SUM(CASE WHEN Occupation IS NULL THEN 1 ELSE 0 END)         AS Occupation_nulls,
    SUM(CASE WHEN TierName IS NULL THEN 1 ELSE 0 END)           AS TierName_nulls,
    SUM(CASE WHEN RegisteredDatetime IS NULL THEN 1 ELSE 0 END) AS RegDatetime_nulls
FROM Member;

-- Only ReturnedDatetime should have NULLs in LoanRecord
SELECT
    SUM(CASE WHEN ReturnedDatetime IS NULL THEN 1 ELSE 0 END) AS ReturnedDatetime_nulls,
    SUM(CASE WHEN StaffID IS NULL THEN 1 ELSE 0 END)          AS StaffID_nulls,
    SUM(CASE WHEN DueDate IS NULL THEN 1 ELSE 0 END)          AS DueDate_nulls
FROM LoanRecord;