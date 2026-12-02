# Library Database and Data Warehouse (MySQL)

A normalised database for a library's day-to-day operations, and a star-schema data warehouse built from it for
analysing borrowing patterns.

Data engineering module, 2026. The database design (part 1) was individual work. The data warehouse (part 2)
was a team project of 3 with equal contributions. In part 2, I wrote analyses 5 and 6 in
`5_dw_analysis_queries.sql`.

## Part 1: Normalised database design

`1_database_design/create_tables.sql` holds the schema: members, membership tiers, staff, books, book copies and
loan records.

Design decisions:

- **BookCopy is a weak entity.** A copy only exists as part of a book, so its key is (BookID, CopyNo).
- **LoanRecord is a weak entity** with the composite key (MemberID, BookID, CopyNo, BorrowedDatetime). No
  surrogate LoanID was in the data, and the borrow time is what separates repeated loans of the same copy by the
  same member.
- **CHECK constraints** enforce valid values in the database itself, such as gender, employment type and copy
  status (Available, On Loan, Lost).

`1_database_design/data_quality_checks/` holds the checks run after loading the data:

| Check | What it verifies |
|---|---|
| `NullChecks.sql` | Only the columns allowed to be empty (Occupation, ReturnedDatetime) contain NULLs |
| `CheckForDupCompositePK.sql` | No duplicate composite keys in BookCopy or LoanRecord |
| `fkIntegrityCheck.sql` | No orphan loans pointing to a missing member, copy or staff member |
| `CheckConstraints.sql` | Copy status only takes the allowed values |
| `Verify14days.sql` | Every due date is exactly 14 days after the borrow date |

## Part 2: Data warehouse

### Pipeline

```
Raw Excel data -> cleaning -> clean CSVs -> OLTP database (MySQL) -> star-schema warehouse -> analysis queries
```

| File | Step |
|---|---|
| `2_data_warehouse/1_oltp_create.sql` | Operational (source) tables |
| `2_data_warehouse/2_oltp_load.sql` | Loads the cleaned CSVs with `LOAD DATA INFILE`, parents before children |
| `2_data_warehouse/3_dw_create.sql` | Star schema |
| `2_data_warehouse/4_dw_load.sql` | Fills the dimensions from the OLTP tables, then the fact table |
| `2_data_warehouse/5_dw_analysis_queries.sql` | Analysis queries on the warehouse |

### Star schema

```mermaid
erDiagram
    FactLoan }o--|| DimDate : "DateSK"
    FactLoan }o--|| DimMember : "MemberSK"
    FactLoan }o--|| DimStaff : "StaffSK"
    FactLoan }o--|| DimBook : "BookSK"
    FactLoan {
        int LoanSK PK
        date StartDate
        int LoanDurationDays
        int DaysLate
    }
    DimDate {
        int DateSK PK
        date FullDate
        string DayName
        int IsWeekend
        int Quarter
        int Year
    }
    DimMember {
        int MemberSK PK
        string MemberID
        string TierName
        int BorrowLimit
    }
    DimStaff {
        int StaffSK PK
        string StaffID
        string Department
    }
    DimBook {
        int BookSK PK
        string BookID
        int CopySeqNo
        string Genre
        string Status
    }
```

- **FactLoan** has one row per completed loan, with two measures: loan duration and days late.
- Every dimension uses an **auto-increment surrogate key**, and keeps the business key (such as MemberID) with a
  unique constraint.
- Membership tier details are **denormalised** into DimMember and DimBook, so analysis queries need fewer joins.
- **DimDate** is generated with a recursive CTE covering every day from 2020 to 2026, with day name, weekend flag,
  month and quarter.
- The fact table's foreign keys are **indexed** for faster joins.

### Data cleaning

Before loading, the raw data was checked for problems that would break the OLTP schema. Examples:

| Problem | Fix |
|---|---|
| Gender stored as "Male"/"Female" but the column is CHAR(1) | Mapped to M and F |
| A member with tier "T00001", which does not exist | Corrected to T0001 |
| One date of birth stored as a date object, the rest as text | Standardised all to YYYY-MM-DD |
| An email cell formatted as a hyperlink | Converted to plain text |

### Analysis queries

| # | Question |
|---|---|
| 1 | Do loans follow a pattern by day of the week? |
| 2 | Which members have a much higher total loan duration than others? |
| 3 | Do higher membership tiers borrow more often and return books more reliably? |
| 4 | Would members in the Advanced and Premium tiers still qualify for their tier? |
| 5 | Are some book genres more popular than others? (mine) |
| 6 | What are the 3 most borrowed books in each genre? (mine) |

Query 6 sums loans across every copy of a book, then ranks books within their genre with
`RANK() OVER (PARTITION BY Genre ...)`. I used `RANK()` instead of `ROW_NUMBER()` on purpose. Ties keep the same
rank, so a genre can return 4 books when two share third place. `ROW_NUMBER()` would pick one of the tied books
at random, and the result could change between runs.

## Run it

Requires MySQL 8. Run the files in each folder in order. The data files are not included in this repository, and
the `LOAD DATA INFILE` paths in `2_oltp_load.sql` point to MySQL's local upload folder, so change them to where
your CSVs are.

## Tech

MySQL 8, SQL (window functions, recursive CTEs, LOAD DATA), dimensional modelling (star schema)
