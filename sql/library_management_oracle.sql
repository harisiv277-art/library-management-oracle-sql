/* =====================================================================
   Library Management System - Oracle SQL
   Tables: branch, employees, members, books, issued_status, return_status
   Tool:   Oracle SQL Developer
   Notes:  Run the script top to bottom. Import the CSV files (Part 2)
           with the SQL Developer "Import Data" wizard before Part 3.
   ===================================================================== */

SET DEFINE OFF;   -- stops SQL Developer treating '&' as a variable prompt


/* =====================================================================
   PART 1: CREATE TABLES
   ===================================================================== */

CREATE TABLE branch (
    branch_id       VARCHAR2(10) PRIMARY KEY,
    manager_id      VARCHAR2(10),
    branch_address  VARCHAR2(30),
    contact_no      VARCHAR2(50)
);

CREATE TABLE employees (
    emp_id     VARCHAR2(10) PRIMARY KEY,
    emp_name   VARCHAR2(30),
    job_title  VARCHAR2(30),
    salary     NUMBER(10,2),
    branch_id  VARCHAR2(10)
);

CREATE TABLE members (
    member_id       VARCHAR2(10) PRIMARY KEY,
    member_name     VARCHAR2(30),
    member_address  VARCHAR2(30),
    reg_date        DATE
);

CREATE TABLE books (
    isbn          VARCHAR2(50) PRIMARY KEY,
    book_title    VARCHAR2(80),
    categories    VARCHAR2(30),
    rental_price  NUMBER(10,2),
    status        VARCHAR2(10),
    author        VARCHAR2(30),
    publisher     VARCHAR2(30)
);

CREATE TABLE issued_status (
    issued_id         VARCHAR2(10) PRIMARY KEY,
    issued_member_id  VARCHAR2(30),
    issued_book_name  VARCHAR2(80),
    issued_date       DATE,
    issued_book_isbn  VARCHAR2(50),
    issued_emp_id     VARCHAR2(10)
);

CREATE TABLE return_status (
    return_id         VARCHAR2(10) PRIMARY KEY,
    issued_id         VARCHAR2(30),
    return_book_name  VARCHAR2(80),
    return_date       DATE,
    return_book_isbn  VARCHAR2(50)
);


/* =====================================================================
   PART 2: LOAD THE DATA
   Import the CSV files in this order using SQL Developer
   (right-click table > Import Data, tick "Header"):
     branch, employees, members, books, issued_status, return_status
   Date columns: set the format to match the CSV (e.g. RRRR-MM-DD).
   ===================================================================== */

-- Row-count check: compare each count with its CSV (lines minus header)
SELECT 'branch' AS t, COUNT(*) AS c FROM branch
UNION ALL SELECT 'employees',     COUNT(*) FROM employees
UNION ALL SELECT 'members',       COUNT(*) FROM members
UNION ALL SELECT 'books',         COUNT(*) FROM books
UNION ALL SELECT 'issued_status', COUNT(*) FROM issued_status
UNION ALL SELECT 'return_status', COUNT(*) FROM return_status;


/* =====================================================================
   PART 3: FOREIGN KEYS
   Added after the load so one bad CSV row cannot stop the import.
   ===================================================================== */

ALTER TABLE employees
    ADD CONSTRAINT fk_emp_branch
    FOREIGN KEY (branch_id) REFERENCES branch(branch_id);

ALTER TABLE issued_status
    ADD CONSTRAINT fk_issued_member
    FOREIGN KEY (issued_member_id) REFERENCES members(member_id);

ALTER TABLE issued_status
    ADD CONSTRAINT fk_issued_book
    FOREIGN KEY (issued_book_isbn) REFERENCES books(isbn);

ALTER TABLE issued_status
    ADD CONSTRAINT fk_issued_emp
    FOREIGN KEY (issued_emp_id) REFERENCES employees(emp_id);

ALTER TABLE return_status
    ADD CONSTRAINT fk_return_book
    FOREIGN KEY (return_book_isbn) REFERENCES books(isbn);


/* =====================================================================
   PART 4: DATA CLEANUP
   books.status held both 'yes' and 'Yes'. Oracle compares text
   case-sensitively, so make every value lowercase.
   ===================================================================== */

SELECT status, COUNT(*) FROM books GROUP BY status;

UPDATE books SET status = LOWER(status);
COMMIT;


/* =====================================================================
   PART 5: CRUD OPERATIONS
   ===================================================================== */

-- Task 1: Insert a new book
INSERT INTO books (isbn, book_title, categories, rental_price, status, author, publisher)
VALUES ('978-1-60129-456-2', 'To Kill a Mockingbird', 'Classic', 6.00, 'yes',
        'Harper Lee', 'J.B. Lippincott & Co.');
COMMIT;

SELECT * FROM books WHERE isbn = '978-1-60129-456-2';

-- Task 2: Update a member's address
UPDATE members
SET    member_address = '125 Oak St'
WHERE  member_id = 'C103';
COMMIT;

-- Task 3: Delete an issue record
DELETE FROM issued_status
WHERE  issued_id = 'IS121';
COMMIT;

-- Task 4: All books issued by one employee
SELECT * FROM issued_status
WHERE  issued_emp_id = 'E101';

-- Task 5: Employees who issued more than one book
SELECT issued_emp_id, COUNT(*) AS book_issued
FROM   issued_status
GROUP  BY issued_emp_id
HAVING COUNT(*) > 1;


/* =====================================================================
   PART 6: CTAS (CREATE TABLE AS SELECT)
   ===================================================================== */

-- Task 6: How many times each book was issued
CREATE TABLE book_issued_cnt AS
SELECT b.isbn,
       b.book_title,
       COUNT(ist.issued_id) AS issue_count
FROM   issued_status ist
JOIN   books b ON ist.issued_book_isbn = b.isbn
GROUP  BY b.isbn, b.book_title;

-- Task 7: Books priced above 7.00
CREATE TABLE expensive_books AS
SELECT * FROM books
WHERE  rental_price > 7.00;

DESC expensive_books;


/* =====================================================================
   PART 7: DATA ANALYSIS
   ===================================================================== */

-- Task 8: Books in one category
SELECT * FROM books
WHERE  categories = 'Classic';

-- Task 9: Rental income and issue count per category
SELECT b.categories,
       SUM(b.rental_price) AS total_rental_income,
       COUNT(*)            AS times_issued
FROM   issued_status ist
JOIN   books b ON ist.issued_book_isbn = b.isbn
GROUP  BY b.categories
ORDER  BY total_rental_income DESC;

-- Task 10: Members registered in the last 180 days
-- Counting back from today returns 0 rows (the sample data ends in 2024),
-- so the second query counts back from the latest registration date.
SELECT * FROM members
WHERE  reg_date >= SYSDATE - 180;

SELECT MIN(reg_date) AS first_reg, MAX(reg_date) AS last_reg FROM members;

SELECT * FROM members
WHERE  reg_date >= (SELECT MAX(reg_date) FROM members) - 180;

-- Task 11: Employees with branch and manager details (self-join)
SELECT e1.emp_id,
       e1.emp_name,
       e1.job_title,
       e1.salary,
       b.branch_id,
       b.branch_address,
       e2.emp_name AS manager_name
FROM   employees e1
JOIN   branch b     ON e1.branch_id = b.branch_id
JOIN   employees e2 ON b.manager_id = e2.emp_id
WHERE  e1.salary >= 50000;

-- Task 12: Books issued but not yet returned
SELECT ist.*
FROM   issued_status ist
LEFT JOIN return_status rs ON rs.issued_id = ist.issued_id
WHERE  rs.return_id IS NULL;

-- Task 13: Members with overdue books (30-day return period)
SELECT ist.issued_member_id,
       m.member_name,
       bk.book_title,
       ist.issued_date,
       TRUNC(CURRENT_DATE) - ist.issued_date AS overdue_days
FROM   issued_status ist
JOIN   members m  ON m.member_id = ist.issued_member_id
JOIN   books bk   ON bk.isbn = ist.issued_book_isbn
LEFT JOIN return_status rs ON rs.issued_id = ist.issued_id
WHERE  rs.return_date IS NULL
  AND  TRUNC(CURRENT_DATE) - ist.issued_date > 30
ORDER  BY ist.issued_member_id;


/* =====================================================================
   PART 8: STORED PROCEDURE - RETURN A BOOK
   Records the return and marks the book available again.
   Turn on View > DBMS Output to see the messages.
   ===================================================================== */

ALTER TABLE return_status ADD book_quality VARCHAR2(15) DEFAULT 'Good';

CREATE OR REPLACE PROCEDURE add_return_records (
    p_return_id     IN VARCHAR2,
    p_issued_id     IN VARCHAR2,
    p_book_quality  IN VARCHAR2
)
AS
    v_isbn       VARCHAR2(50);
    v_book_name  VARCHAR2(80);
BEGIN
    -- find the book that was issued
    SELECT issued_book_isbn, issued_book_name
    INTO   v_isbn, v_book_name
    FROM   issued_status
    WHERE  issued_id = p_issued_id;

    -- record the return
    INSERT INTO return_status
        (return_id, issued_id, return_book_name, return_date, return_book_isbn, book_quality)
    VALUES
        (p_return_id, p_issued_id, v_book_name, SYSDATE, v_isbn, p_book_quality);

    -- make the book available again
    UPDATE books
    SET    status = 'yes'
    WHERE  isbn = v_isbn;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Thank you for returning the book: ' || v_book_name);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('No issue record found for ' || p_issued_id);
END add_return_records;
/

-- Test: before
SELECT * FROM books          WHERE isbn = '978-0-307-58837-1';
SELECT * FROM issued_status  WHERE issued_id = 'IS135';

-- Test: call
BEGIN
    add_return_records('RS138', 'IS135', 'Good');
END;
/

BEGIN
    add_return_records('RS148', 'IS140', 'Good');
END;
/

-- Test: after
SELECT * FROM return_status WHERE issued_id IN ('IS135', 'IS140');

SELECT isbn, status
FROM   books
WHERE  isbn IN (SELECT issued_book_isbn FROM issued_status
                WHERE  issued_id IN ('IS135', 'IS140'));


/* =====================================================================
   PART 9: REPORTS (CTAS)
   ===================================================================== */

-- Task 14: Branch performance report
CREATE TABLE branch_report AS
SELECT b.branch_id,
       b.manager_id,
       COUNT(ist.issued_id) AS number_books_issued,
       COUNT(rs.return_id)  AS number_books_return,
       SUM(bk.rental_price) AS total_revenue
FROM   issued_status ist
JOIN   employees e ON e.emp_id = ist.issued_emp_id
JOIN   branch b    ON e.branch_id = b.branch_id
LEFT JOIN return_status rs ON rs.issued_id = ist.issued_id
JOIN   books bk    ON bk.isbn = ist.issued_book_isbn
GROUP  BY b.branch_id, b.manager_id;

SELECT * FROM branch_report;

-- Task 15: Active members (issued a book in the 2 months before the
-- latest issue date in the data; the sample data ends in 2024)
CREATE TABLE active_members AS
SELECT * FROM members
WHERE  member_id IN (
           SELECT DISTINCT issued_member_id
           FROM   issued_status
           WHERE  issued_date >= ADD_MONTHS((SELECT MAX(issued_date) FROM issued_status), -2)
       );

SELECT * FROM active_members;

-- Task 16: Top 3 employees by number of books issued
SELECT *
FROM (
    SELECT e.emp_name,
           b.branch_id,
           COUNT(ist.issued_id) AS no_books_issued
    FROM   issued_status ist
    JOIN   employees e ON e.emp_id = ist.issued_emp_id
    JOIN   branch b    ON e.branch_id = b.branch_id
    GROUP  BY e.emp_id, e.emp_name, b.branch_id
    ORDER  BY no_books_issued DESC
)
WHERE ROWNUM <= 3;

-- Task 17: Members who issued a "damaged" book more than twice.
-- Returns 0 rows: the sample data has no books with status 'damaged'
-- and no member issued the same book more than once.
SELECT m.member_name,
       bk.book_title,
       COUNT(*) AS times_issued_damaged
FROM   issued_status ist
JOIN   members m ON m.member_id = ist.issued_member_id
JOIN   books bk  ON bk.isbn = ist.issued_book_isbn
WHERE  LOWER(bk.status) = 'damaged'
GROUP  BY m.member_id, m.member_name, bk.isbn, bk.book_title
HAVING COUNT(*) > 2;


/* =====================================================================
   PART 10: STORED PROCEDURE - ISSUE A BOOK
   Issues the book only if its status is 'yes' (available).
   ===================================================================== */

CREATE OR REPLACE PROCEDURE issue_book (
    p_issued_id         IN VARCHAR2,
    p_issued_member_id  IN VARCHAR2,
    p_issued_book_isbn  IN VARCHAR2,
    p_issued_emp_id     IN VARCHAR2
)
AS
    v_status  VARCHAR2(10);
    v_title   VARCHAR2(80);
BEGIN
    -- check whether the book is available
    SELECT status, book_title
    INTO   v_status, v_title
    FROM   books
    WHERE  isbn = p_issued_book_isbn;

    IF v_status = 'yes' THEN
        INSERT INTO issued_status
            (issued_id, issued_member_id, issued_book_name, issued_date, issued_book_isbn, issued_emp_id)
        VALUES
            (p_issued_id, p_issued_member_id, v_title, SYSDATE, p_issued_book_isbn, p_issued_emp_id);

        UPDATE books
        SET    status = 'no'
        WHERE  isbn = p_issued_book_isbn;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Book records added successfully for book isbn : ' || p_issued_book_isbn);
    ELSE
        DBMS_OUTPUT.PUT_LINE('Sorry to inform you the book you have requested is unavailable book_isbn: ' || p_issued_book_isbn);
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('No book found with ISBN ' || p_issued_book_isbn);
END issue_book;
/

-- Test: before
SELECT isbn, book_title, status
FROM   books
WHERE  isbn IN ('978-0-553-29698-2', '978-0-375-41398-8');

-- Test: first book is available ('yes'), second is out ('no')
BEGIN
    issue_book('IS155', 'C108', '978-0-553-29698-2', 'E104');
END;
/

BEGIN
    issue_book('IS156', 'C108', '978-0-375-41398-8', 'E104');
END;
/

-- Test: after (only IS155 should exist)
SELECT * FROM issued_status WHERE issued_id IN ('IS155', 'IS156');

SELECT isbn, book_title, status
FROM   books
WHERE  isbn IN ('978-0-553-29698-2', '978-0-375-41398-8');
