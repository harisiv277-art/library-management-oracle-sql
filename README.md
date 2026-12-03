[README.md](https://github.com/user-attachments/files/35795869/README.md)
# Library Management System using Oracle SQL

## Objective

Build a library database in Oracle, load it from CSV files, and answer day-to-day questions about books, members, employees and branches. The project covers table design, CRUD operations, CTAS tables, joins, subqueries and two stored procedures (issue a book, return a book).

## Tools

Oracle Database, Oracle SQL Developer

## Dataset

Six tables loaded from the CSV files in `data/`:

| Table | Rows | Purpose |
|---|---|---|
| branch | 5 | Library branches and their managers |
| employees | 11 | Staff, each assigned to a branch |
| members | 12 | People who borrow books |
| books | 35 | Book catalogue with rental price and availability |
| issued_status | 35 | One row per book issued |
| return_status | 18 | One row per book returned |

## Database Design

![ERD](images/library_erd.png)

Foreign keys:

- `employees.branch_id` references `branch.branch_id`
- `issued_status.issued_member_id` references `members.member_id`
- `issued_status.issued_book_isbn` references `books.isbn`
- `issued_status.issued_emp_id` references `employees.emp_id`
- `return_status.return_book_isbn` references `books.isbn`

The ERD image was drawn from the original PostgreSQL version of the project. In my Oracle tables the column names follow the CSV headers: `job_title` (employees) and `categories` (books).

## SQL Concepts Used

CREATE TABLE and constraints, INSERT / UPDATE / DELETE, CTAS, JOINs (including self-join and LEFT JOIN), GROUP BY / HAVING, subqueries, date arithmetic, ROWNUM for top-N, PL/SQL stored procedures with exception handling, DBMS_OUTPUT

## How to Run

1. Create a schema (user) for the project and grant it the privileges it needs. Replace the password with your own:

```sql
CREATE USER library_user IDENTIFIED BY <your_password>;
GRANT CONNECT, RESOURCE, CREATE PROCEDURE TO library_user;
ALTER USER library_user QUOTA UNLIMITED ON USERS;
```

2. Connect as `library_user` in SQL Developer.
3. Run Part 1 of `sql/library_management_oracle.sql` to create the tables.
4. Import the CSV files from `data/` with the **Import Data** wizard (right-click the table). Tick **Header**, and set the date format of the date columns to match the CSV (for example `RRRR-MM-DD`). Import in this order: branch, employees, members, books, issued_status, return_status.
5. Run the row-count query in Part 2 and compare each count with the table above.
6. Run the rest of the script from Part 3 onwards. Turn on **View > DBMS Output** to see the procedure messages.

The procedure test calls (for example `IS135` and `IS155`) add rows and change book statuses, so run them once.

## Tasks Covered

| Part | Tasks |
|---|---|
| 1 to 3 | Create tables, load data, add foreign keys |
| 4 | Clean the data (`yes` and `Yes` in `books.status` made consistent) |
| 5 | CRUD: insert a book, update a member's address, delete an issue record, filter and count issues |
| 6 | CTAS: issue count per book, books above a rental price |
| 7 | Analysis: rental income by category, recent members, employees with branch and manager, unreturned books, overdue members |
| 8 | Stored procedure `add_return_records`: records a return and marks the book available |
| 9 | Reports: branch performance, active members, top 3 employees, damaged-book issues |
| 10 | Stored procedure `issue_book`: issues a book only if it is available |

## Oracle Notes

This project was first written for PostgreSQL. Changes needed for Oracle:

- `VARCHAR` becomes `VARCHAR2`, and `DECIMAL` becomes `NUMBER`
- No `AS` for table aliases (`issued_status ist`, not `issued_status AS ist`)
- No `GROUP BY 1`; column names are written out
- Dates: `ADD_MONTHS(...)` and `date - 180` instead of `INTERVAL '2 month'`
- Top-N with `ROWNUM <= 3` (or `FETCH FIRST 3 ROWS ONLY`)
- Procedures use `AS ... END; /` instead of `LANGUAGE plpgsql`, `DBMS_OUTPUT.PUT_LINE` instead of `RAISE NOTICE`, and an explicit `COMMIT`

## Notes on the Data

- Dates in the sample data run from 2021 to 2024, so queries based on today's date return no rows. The "last 180 days" and "last 2 months" tasks count back from the latest date in the data instead.
- `books.status` had `yes` and `Yes` mixed, so it was made lowercase before the procedures were written.
- The "damaged books issued more than twice" query returns no rows, because no book has the status `damaged` and no member issued the same book more than once.

## Files

- `sql/library_management_oracle.sql`: table creation, foreign keys, all queries and both procedures
- `data/`: CSV files used to load the tables
- `images/library_erd.png`: database diagram
