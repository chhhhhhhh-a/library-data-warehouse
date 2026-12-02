-- =====================================================================
-- DW_create.sql
-- Data Warehouse: CA2DW2B2305  (Class 2B23, Group 05)
-- Star schema: FactLoan + DimDate, DimMember, DimStaff, DimBook
-- All tables use an AUTO_INCREMENT surrogate key.
-- =====================================================================

DROP DATABASE IF EXISTS CA2DW2B2305;
CREATE DATABASE CA2DW2B2305;
USE CA2DW2B2305;

-- ---------------------------------------------------------------------
-- DimDate  (day-level calendar referenced by the loan start date)
-- ---------------------------------------------------------------------
CREATE TABLE DimDate (
    DateSK        INT AUTO_INCREMENT PRIMARY KEY,   -- surrogate key
    FullDate      DATE        NOT NULL,
    DayOfMonth    INT         NOT NULL,
    DayName       VARCHAR(10) NOT NULL,
    DayOfWeekNum  INT         NOT NULL,             -- 1=Sunday ... 7=Saturday
    IsWeekend     TINYINT     NOT NULL,             -- store small values in this case 1 = Sat/Sun, else 0
    MonthNum      INT         NOT NULL,
    MonthName     VARCHAR(10) NOT NULL,
    Quarter       INT         NOT NULL,
    Year          INT         NOT NULL,
    UNIQUE KEY uq_dimdate_fulldate (FullDate)       -- Ensure unique values for FullDate
);

-- ---------------------------------------------------------------------
-- DimMember (member tier attributes denormalised in)
-- ---------------------------------------------------------------------
CREATE TABLE DimMember (
    MemberSK             INT AUTO_INCREMENT PRIMARY KEY,   -- surrogate key
    MemberID             CHAR(10)     NOT NULL,            -- business key
    Name                 VARCHAR(100) NOT NULL,
    Gender               CHAR(1)      NOT NULL,
    DOB                  DATE         NOT NULL,
    Occupation           VARCHAR(50)  NULL,
    RegistrationDatetime DATETIME     NOT NULL,
    TierID               CHAR(10)     NOT NULL,
    TierName             VARCHAR(20)  NOT NULL,
    TierLevel            INT          NOT NULL,
    BorrowLimit          INT          NOT NULL,
    UNIQUE KEY uq_dimmember_memberid (MemberID)             -- Ensures unique MemberID values
);

-- ---------------------------------------------------------------------
-- DimStaff (
-- ---------------------------------------------------------------------
CREATE TABLE DimStaff (
    StaffSK        INT AUTO_INCREMENT PRIMARY KEY,   -- surrogate key
    StaffID        CHAR(10)     NOT NULL,            -- business key
    Name           VARCHAR(100) NOT NULL,
    Gender         CHAR(1)      NOT NULL,
    EmploymentType VARCHAR(20)  NOT NULL,
    StartDate      DATE         NOT NULL,
    Department     VARCHAR(50)  NOT NULL,
    DOB            DATE         NOT NULL,
    UNIQUE KEY uq_dimstaff_staffid (StaffID)         -- Ensure unique StaffID values
);

-- ---------------------------------------------------------------------
-- DimBook  (one row per physical copy)
--          Book attributes + MinTier denormalised in
-- ---------------------------------------------------------------------
CREATE TABLE DimBook (
    BookSK      INT AUTO_INCREMENT PRIMARY KEY,   -- surrogate key
    BookID      CHAR(10)     NOT NULL,            -- business key (with CopySeqNo)
    CopySeqNo   INT          NOT NULL,
    Title       VARCHAR(200) NOT NULL,
    Author      VARCHAR(100) NOT NULL,
    Genre       VARCHAR(50)  NOT NULL,
    MinTierID   CHAR(10)     NOT NULL,
    MinTierName VARCHAR(20)  NOT NULL,
    Status      VARCHAR(20)  NOT NULL,            -- current copy status snapshot
    UNIQUE KEY uq_dimbook_copy (BookID, CopySeqNo)  -- Ensure unique combination of BookID CopySeqNo value
);

-- ---------------------------------------------------------------------
-- FactLoan  (one row per completed loan transaction)
--   PK  : LoanSK (surrogate)
--   FKs : DateSK, MemberSK, StaffSK, BookSK
--   Degenerate dim (lives in the fact table but is not a foreign key to any dimension): StartDate 
--   Measures       : LoanDurationDays, DaysLate
-- ---------------------------------------------------------------------
CREATE TABLE FactLoan (
    LoanSK           INT AUTO_INCREMENT PRIMARY KEY,   -- surrogate key
    DateSK           INT      NOT NULL,
    MemberSK         INT      NOT NULL,
    StaffSK          INT      NOT NULL,
    BookSK           INT      NOT NULL,
    StartDate        DATE NOT NULL,                -- degenerate dimension
    LoanDurationDays INT      NOT NULL,                -- measure
    DaysLate         INT      NOT NULL,                -- measure
    CONSTRAINT fk_fact_date   FOREIGN KEY (DateSK)   REFERENCES DimDate(DateSK),
    CONSTRAINT fk_fact_member FOREIGN KEY (MemberSK) REFERENCES DimMember(MemberSK),
    CONSTRAINT fk_fact_staff  FOREIGN KEY (StaffSK)  REFERENCES DimStaff(StaffSK),
    CONSTRAINT fk_fact_book   FOREIGN KEY (BookSK)   REFERENCES DimBook(BookSK)
);

-- Index the fact FK columns for faster dimension joins
CREATE INDEX idx_fact_date   ON FactLoan(DateSK);
CREATE INDEX idx_fact_member ON FactLoan(MemberSK);
CREATE INDEX idx_fact_staff  ON FactLoan(StaffSK);
CREATE INDEX idx_fact_book   ON FactLoan(BookSK);
