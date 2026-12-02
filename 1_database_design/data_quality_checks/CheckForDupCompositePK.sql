-- Check BookCopy composite PK
SELECT BookID, CopyNo, COUNT(*) AS Count
FROM BookCopy
GROUP BY BookID, CopyNo
HAVING COUNT(*) > 1;

-- Check LoanRecord composite PK
SELECT MemberID, BookID, CopyNo, BorrowedDatetime, COUNT(*) AS Count
FROM LoanRecord
GROUP BY MemberID, BookID, CopyNo, BorrowedDatetime
HAVING COUNT(*) > 1;