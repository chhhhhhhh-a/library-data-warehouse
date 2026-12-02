-- ---------- 1. MembershipTier (no FK dependency, load first) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/MembershipTier.csv'
INTO TABLE MembershipTier
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n' 
IGNORE 1 ROWS
(TierID, TierName, TierLevel, BorrowLimit);
 
-- ---------- 2. Member (FK -> MembershipTier) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/clean_Member.csv'
INTO TABLE Member
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"' 
LINES TERMINATED BY '\r\n' -- row terminator matches this file's actual line endings
IGNORE 1 ROWS    -- first row is attribute name 
(MemberID, Name, Contact, DOB, Gender, @Occupation, RegistrationDatetime, TierID)
SET Occupation = NULLIF(@Occupation, ''); -- blank Occupation -> NULL
 
-- ---------- 3. Staff (no FK dependency) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/clean_Staff.csv'
INTO TABLE Staff
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(StaffID, Name, Contact, Gender, EmploymentType, StartDate, Department, DOB);
 
-- ---------- 4. Book (FK -> MembershipTier) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/clean_Book.csv'
INTO TABLE Book
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(BookID, Title, Author, Genre, MinTierID);
 
-- ---------- 5. BookCopy (FK -> Book) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/clean_BookCopy.csv'
INTO TABLE BookCopy
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(BookID, CopySeqNo, Status);
 
-- ---------- 6. Loan (FK -> Member, Staff, BookCopy) ----------
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.04/Uploads/clean_Loan.csv'
INTO TABLE Loan
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(MemberID, BookID, CopySeqNo, StaffID, StartDatetime, DueDate, @ReturnDatetime)
SET ReturnDatetime = NULLIF(@ReturnDatetime, ''); -- blank ReturnDatetime -> NULL (not yet returned)