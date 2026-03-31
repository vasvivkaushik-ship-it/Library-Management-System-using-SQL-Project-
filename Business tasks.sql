--Project Tasks
SELECT * FROM members;
SELECT * FROM employees;
SELECT * FROM books;
SELECT * FROM issued_status;
SELECT * FROM return_status;
SELECT * FROM branch;

--Task 1: Create a New Book Record -- "978-1-60129-456-2', 'To Kill a Mockingbird', 'Classic', 6.00, 'yes', 'Harper Lee', 'J.B. Lippincott & Co.')"
INSERT INTO books 
VALUES ('978-1-60129-456-2', 'To Kill a Mockingbird', 'Classic', 6.00, 'yes', 'Harper Lee', 'J.B. Lippincott & Co.');

-- Task 2: Update an Existing Member's Address
UPDATE members
SET member_address='Sainik Colony'
WHERE member_id='C101';

-- Task 3: Delete a Record from the Issued Status Table 
DELETE FROM issued_status
WHERE issued_id = 'IS121';

-- Task 4: Retrieve All Books Issued by a Specific Employee -- Objective: Select all books issued by the employee with emp_id = 'E101'.
SELECT issued_book_name FROM issued_status
WHERE issued_emp_id='E101';

-- Task 5: List Members Who Have Issued More Than One Book -- Objective: Use GROUP BY to find members who have issued more than one book.
SELECT i.issued_emp_id, e.emp_name
FROM issued_status i
INNER JOIN
employees e
ON e.emp_id=i.issued_emp_id
GROUP BY i.issued_emp_id, e.emp_name
HAVING COUNT(i.issued_emp_id)>1 AS ;

-- Task 6: Create Summary Tables: Used CTAS to generate new tables based on query results - each book and total book_issued_cnt
CREATE TABLE book_summary AS
SELECT b.isbn,b.book_title,COUNT(i.issued_id) AS total_books FROM
books b
JOIN 
issued_status i
ON b.isbn=i.issued_book_isbn
GROUP BY b.isbn,b.book_title;
SELECT*FROM book_summary

-- Task 7. Retrieve All Books in a Specific Category:
SELECT*FROM books
WHERE category='Classic';

-- Task 8: Find Total Rental Income by Category:
SELECT b.category, SUM(b.rental_price) AS Rent_books,
COUNT(*)
FROM books b
JOIN
issued_status i
ON b.isbn=i.issued_book_isbn
GROUP BY b.category;

-- Task 9: List Members Who Registered in the Last 180 Days:
SELECT member_name,reg_date FROM members
WHERE reg_date>= CURRENT_DATE - INTERVAL '180 DAYS';

-- task 10 List Employees with Their Branch Manager's Name and their branch details:
SELECT e1.*,b.manager_id,e2.emp_name
FROM employees e1
JOIN
branch b
ON b.branch_id=e1.branch_id
JOIN
employees e2
ON e2.emp_id=b.manager_id;

-- Task 11. Create a Table of Books with Rental Price Above a Certain Threshold 7USD:
CREATE TABLE price_above_threshold AS
SELECT book_title,rental_price FROM books
WHERE rental_price>7.00
SELECT*FROM price_above_threshold;

-- Task 12: Retrieve the List of Books Not Yet Returned
SELECT 
DISTINCT issued_book_name
FROM
issued_status i
LEFT JOIN
return_status r
ON i.issued_id=r.issued_id
WHERE return_id IS NULL;

--Advanced Queries

--Task 13: Identify Members with Overdue Books. 
--Write a query to identify members who have overdue books (assume a 30-day return period). Display the member's_id, member's name, book title, issue date, and days overdue.
SELECT m.member_id,m.member_name,b.book_title,i.issued_date,
CURRENT_DATE-issued_date AS Overdue_books
FROM
issued_status i
JOIN
members m
ON i.issued_member_id=m.member_id
JOIN
books b
ON b.isbn = i.issued_book_isbn
LEFT JOIN 
return_status r
ON i.issued_id=r.issued_id
WHERE r.return_date IS NULL
AND
CURRENT_DATE-issued_date>30
ORDER BY m.member_id;

--Task 14: Update Book Status on Return
--Write a query to update the status of books in the books table to "Yes" when they are returned (based on entries in the return_status table).
CREATE OR REPLACE PROCEDURE return_records(p_return_id VARCHAR(10),p_issued_id VARCHAR(30), p_book_quality VARCHAR(15))
LANGUAGE plpgsql
AS $$
DECLARE
v_isbn VARCHAR(50);
v_titles VARCHAR(80);

BEGIN
INSERT INTO return_status(return_id,issued_id,return_date,book_quality)
VALUES
(p_return_id,p_issued_id,CURRENT_DATE,P_book_quality);

SELECT 
issued_book_isbn,
issued_book_name
INTO 
v_isbn,
v_titles
FROM issued_status
WHERE issued_book_isbn=v_isbn;

UPDATE books
SET status='yes'
WHERE isbn=v_isbn;
RAISE NOTICE 'THANK YOU';

END;
$$

--TESTING FUNCTION
CALL return_records('RS138', 'IS135', 'Good');

--Task 15: Branch Performance Report
--Create a query that generates a performance report for each branch, showing the number of books issued, the number of books returned, and the total revenue generated from book rentals.
DROP TABLE IF EXISTS branch_reports;
CREATE TABLE branch_reports AS
SELECT b.branch_id,b.manager_id,COUNT(i.issued_id) AS books_issued,COUNT(r.return_id) AS books_returned,SUM(bb.rental_price) AS revenue
FROM issued_status i
JOIN employees e
ON i.issued_emp_id=e.emp_id
JOIN branch b
ON e.branch_id=b.branch_id
LEFT JOIN return_status r
ON i.issued_id=r.issued_id
JOIN books bb
ON i.issued_book_isbn = bb.isbn
GROUP BY b.branch_id,b.manager_id;
SELECT*FROM branch_reports;

--Task 16: CTAS: Create a Table of Active Members
--Use the CREATE TABLE AS (CTAS) statement to create a new table active_members containing members who have issued at least one book in the last 2 months.
CREATE TABLE active_members AS
SELECT*FROM members
WHERE member_id IN (SELECT DISTINCT issued_member_id 
                     FROM issued_status
					 WHERE issued_date>=CURRENT_DATE-INTERVAL '2 months');
SELECT*FROM active_members;

--Task 17: Find Employees with the Most Book Issues Processed
--Write a query to find the top 3 employees who have processed the most book issues. Display the employee name, number of books processed, and their branch.
SELECT e.emp_name,b.*,COUNT(i.issued_id) AS books_processed
FROM issued_status i
JOIN employees e
ON e.emp_id=issued_emp_id
JOIN branch b
ON b.branch_id=e.branch_id
GROUP BY 1,2 ORDER BY books_processed DESC LIMIT 3;	

--Task 18: Identify Members Issuing High-Risk Books
--Write a query to identify members who have issued books more than twice with the status "damaged" in the books table. Display the member name, book title, and the number of times they've issued damaged books.
SELECT m.member_name,b.book_title,COUNT(*) as Damaged_count
FROM members m
JOIN issued_status i
ON i.issued_member_id = m.member_id
JOIN books b
ON b.isbn=i.issued_book_isbn
JOIN return_status r
ON i.issued_id = r.issued_id
WHERE r.book_quality='Damaged'
GROUP BY m.member_name,b.book_title;

/*Task 19: Stored Procedure Objective: Create a stored procedure to manage the status of books in a library system. Description: Write a stored procedure that updates the status of a book in the library based on its issuance. 
The procedure should function as follows: The stored procedure should take the book_id as an input parameter. The procedure should first check if the book is available (status = 'yes'). If the book is available, it should be 
issued, and the status in the books table should be updated to 'no'. If the book is not available (status = 'no'), the procedure should return an error message indicating that the book is currently not available.*/
CREATE OR REPLACE PROCEDURE issue_books(p_issued_id VARCHAR(10),p_issued_member_id VARCHAR(30),p_issued_emp_id VARCHAR(10),
p_issued_book_isbn VARCHAR(30))
LANGUAGE plpgsql
AS $$
DECLARE
v_status VARCHAR(10);

BEGIN
  SELECT status INTO v_status FROM books
  WHERE isbn=p_issued_book_isbn;
  IF v_status='yes' THEN
          INSERT INTO issue_books(issued_id,issued_member_id,issued_date,issued_book_isbn,issued_emp_id)
		  VALUES(p_issued_id,p_issued_member_id,p_issued_date,p_issued_book_isbn,p_issued_emp_id);

		  UPDATE books
		     SET status='NO'
		  WHERE isbn=p_issued_book_isbn;

		  RAISE NOTICE 'Book records added successfully for book_isbn : %', p_issued_book_isbn;
 ELSE 
 RAISE NOTICE 'Sorry, the book you have requested is unavailable book_isbn: %', p_issued_book_isbn;
 END IF;
END;
$$

/*Task 20: Create Table As Select (CTAS) Objective: Create a CTAS (Create Table As Select) query to identify overdue books and calculate fines.
Description: Write a CTAS query to create a new table that lists each member and the books they have issued but not returned within 30 days.
The table should include: The number of overdue books. The total fines, with each day's fine calculated at $0.50. 
The number of books issued by each member. The resulting table should show: Member ID Number of overdue books Total fines*/
CREATE TABLE overdue_fines AS
SELECT 
    i.issued_member_id AS member_id,

    COUNT(CASE 
        WHEN (CURRENT_DATE - i.issued_date) > 30 
        AND r.return_id IS NULL 
        THEN 1 
    END) AS overdue_books,

    SUM(CASE 
        WHEN (CURRENT_DATE - i.issued_date) > 30 
        AND r.return_id IS NULL 
        THEN (CURRENT_DATE - i.issued_date - 30) * 0.5
        ELSE 0
    END) AS total_fines,

    COUNT(i.issued_id) AS total_books_issued

FROM issued_status i
LEFT JOIN return_status r
ON i.issued_id = r.issued_id

GROUP BY i.issued_member_id;
SELECT*FROM overdue_fines;



 