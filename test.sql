CREATE OR REPLACE TYPE author_list_t AS TABLE OF NUMBER(6,0);
/

-- Custom type to pass a list of category names (strings)
CREATE OR REPLACE TYPE category_list_t AS TABLE OF VARCHAR2(50);

CREATE OR REPLACE PROCEDURE add_book (
    p_titulo     IN VARCHAR2,
    p_authors    IN author_list_t,
    p_categories IN category_list_t
)
AS
    p_idl NUMBER(5, 0); -- Declare local variables in the AS section
BEGIN
    -- Get the next value from the sequence for the book ID
    -- Assuming 'l_id' is a sequence name (e.g., BOOKS_SEQ.NEXTVAL)
    SELECT l_id.NEXTVAL INTO p_idl FROM DUAL;

    IF p_authors IS NULL OR p_authors.COUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20000, 'ALL BOOKS MUST HAVE AT LEAST 1 AUTHOR');
    END IF;

    IF p_categories IS NULL OR p_categories.COUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20000, 'ALL BOOKS MUST HAVE AT LEAST 1 CATEGORY');
    END IF;

    -- Insert the new book title into the 'livros' table
    INSERT INTO livros (titulo, idl)
    VALUES (p_titulo, p_idl);

    --- For each author in the provided list, add an entry to the 'escrito' table
    FOR i IN 1..p_authors.COUNT LOOP
        INSERT INTO escrito (ida, idl)
        VALUES (p_authors(i), p_idl);
    END LOOP;

    -- For each category in the provided list, add an entry to the 'categorisado' table
    FOR i IN 1..p_categories.COUNT LOOP
        INSERT INTO categorisado (idl, nomec)
        VALUES (p_idl, p_categories(i));
    END LOOP;

    -- Commit the transaction to make the changes permanent
    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        -- Rollback any changes if an error occurs
        ROLLBACK;
        -- Re-raise the error with a custom message
        RAISE_APPLICATION_ERROR(-20001, 'An error occurred in add_book procedure: ' || SQLERRM);
END add_book;
/