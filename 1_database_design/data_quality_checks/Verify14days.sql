SELECT MemberID, BookID, CopyNo, BorrowedDatetime, DueDate,
       DATE_ADD(DATE(BorrowedDatetime), INTERVAL 14 DAY) AS ExpectedDueDate,
       CASE WHEN DueDate = DATE_ADD(DATE(BorrowedDatetime), INTERVAL 14 DAY)
            THEN 'OK' ELSE 'MISMATCH' END AS Check_Result
FROM LoanRecord
LIMIT 10000;

-- Count any mismatches across all 1000 rows
SELECT COUNT(*) AS Mismatches
FROM LoanRecord
WHERE DueDate != DATE_ADD(DATE(BorrowedDatetime), INTERVAL 14 DAY);