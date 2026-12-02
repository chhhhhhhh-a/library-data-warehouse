-- Check for orphan MemberID in LoanRecord
SELECT * FROM LoanRecord
WHERE MemberID NOT IN (SELECT MemberID FROM Member);

-- Check for orphan BookID/CopyNo in LoanRecord
SELECT * FROM LoanRecord
WHERE (BookID, CopyNo) NOT IN (SELECT BookID, CopyNo FROM BookCopy);

-- Check for orphan StaffID in LoanRecord
SELECT * FROM LoanRecord
WHERE StaffID NOT IN (SELECT StaffID FROM Staff);