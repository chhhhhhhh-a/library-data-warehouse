CREATE TABLE MembershipTier (
    TierName        VARCHAR(10)     NOT NULL,
    BorrowLimit     INT             NOT NULL,
    CONSTRAINT pk_MembershipTier PRIMARY KEY (TierName)
);

CREATE TABLE Member (
    MemberID            VARCHAR(10)     NOT NULL,
    FullName            VARCHAR(100)    NOT NULL,
    ContactEmail        VARCHAR(100)    NOT NULL,
    DateOfBirth         DATE            NOT NULL,
    Gender              CHAR(1)     NOT NULL,
    Occupation          VARCHAR(50)     NULL,
    RegisteredDatetime  DATETIME        NOT NULL,
    TierName            VARCHAR(10)     NOT NULL,
    CONSTRAINT pk_Member PRIMARY KEY (MemberID),
    CONSTRAINT fk_Member_Tier FOREIGN KEY (TierName)
        REFERENCES MembershipTier(TierName),
	CONSTRAINT chk_Member_Gender CHECK (Gender IN ('M', 'F'))

);

CREATE TABLE Staff (
    StaffID             VARCHAR(10)     NOT NULL,
    FullName            VARCHAR(100)    NOT NULL,
    ContactEmail        VARCHAR(100)    NOT NULL,
    Gender              CHAR(1)     NOT NULL,
    EmploymentType      VARCHAR(10)     NOT NULL,
    StartDate           DATE            NOT NULL,
    Department          VARCHAR(50)     NOT NULL,
    DateOfBirth         DATE            NOT NULL,
    CONSTRAINT pk_Staff PRIMARY KEY (StaffID),
    CONSTRAINT chk_Staff_Gender CHECK (Gender IN ('M', 'F')),
    CONSTRAINT chk_Staff_EmploymentType CHECK (EmploymentType IN ('Full-time', 'Part-time'))
);

CREATE TABLE Book (
    BookID              VARCHAR(10)     NOT NULL,
    Title               VARCHAR(200)    NOT NULL,
    Author              VARCHAR(100)    NOT NULL,
    Genre               VARCHAR(50)     NOT NULL,
    MinMemTierToBorrow  VARCHAR(10)     NOT NULL,
    CONSTRAINT pk_Book PRIMARY KEY (BookID),
    CONSTRAINT fk_Book_Tier FOREIGN KEY (MinMemTierToBorrow)
        REFERENCES MembershipTier(TierName)
);

CREATE TABLE BookCopy (
    BookID      VARCHAR(10)     NOT NULL,
    CopyNo      INT             NOT NULL,
    Status      VARCHAR(10)     NOT NULL,
    CONSTRAINT pk_BookCopy PRIMARY KEY (BookID, CopyNo),
    CONSTRAINT fk_BookCopy_Book FOREIGN KEY (BookID)
        REFERENCES Book(BookID),
    CONSTRAINT chk_BookCopy_Status CHECK (Status IN ('Available', 'On Loan', 'Lost'))
);

CREATE TABLE LoanRecord (
    MemberID            VARCHAR(10)     NOT NULL,
    BookID              VARCHAR(10)     NOT NULL,
    CopyNo              INT             NOT NULL,
    BorrowedDatetime    DATETIME        NOT NULL,
    StaffID             VARCHAR(10)     NOT NULL,
    DueDate             DATE            NOT NULL,
    ReturnedDatetime    DATETIME        NULL,
    CONSTRAINT pk_LoanRecord PRIMARY KEY (MemberID, BookID, CopyNo, BorrowedDatetime),
    CONSTRAINT fk_LoanRecord_Member FOREIGN KEY (MemberID)
        REFERENCES Member(MemberID),
    CONSTRAINT fk_LoanRecord_BookCopy FOREIGN KEY (BookID, CopyNo)
        REFERENCES BookCopy(BookID, CopyNo),
    CONSTRAINT fk_LoanRecord_Staff FOREIGN KEY (StaffID)
        REFERENCES Staff(StaffID)
);