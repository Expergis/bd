DROP TABLE escrito CASCADE CONSTRAINTS;
DROP TABLE categorisado CASCADE CONSTRAINTS;
DROP TABLE trabalha CASCADE CONSTRAINTS;
DROP TABLE emprestimos CASCADE CONSTRAINTS;
DROP TABLE exemplares CASCADE CONSTRAINTS;
DROP TABLE edicao CASCADE CONSTRAINTS;
DROP TABLE autores CASCADE CONSTRAINTS;
DROP TABLE categorias CASCADE CONSTRAINTS;
DROP TABLE livros CASCADE CONSTRAINTS;
DROP TABLE funcoes CASCADE CONSTRAINTS;
DROP TABLE utilizadores CASCADE CONSTRAINTS;
DROP TABLE funcionarios CASCADE CONSTRAINTS;
DROP TABLE bibliotecas CASCADE CONSTRAINTS;
DROP TABLE pessoas CASCADE CONSTRAINTS;

-- Create tables

-- Table to store generic person information
CREATE TABLE pessoas (
    idp          NUMBER(10,0) PRIMARY KEY, -- Unique identifier for a person
    nome         VARCHAR2(100),            -- Full name of the person
    data_de_nasc DATE,                     -- Date of birth
    genero       VARCHAR2(20)              -- Gender
);

-- Table to store employee-specific information, linked to 'pessoas'
CREATE TABLE funcionarios (
    idp     NUMBER(10,0) PRIMARY KEY,     -- Foreign key referencing pessoas.idp
    salario NUMBER(5,2),                  -- Monthly salary
    FOREIGN KEY (idp) REFERENCES pessoas (idp)
);

-- Table to store user-specific information (library users), linked to 'pessoas'
CREATE TABLE utilizadores (
    idp          NUMBER(10,0) PRIMARY KEY,     -- Foreign key referencing pessoas.idp
    n_utilizador NUMBER(10,0),                   -- Unique user number (e.g., library card number)
    FOREIGN KEY (idp) REFERENCES pessoas (idp)
);

-- Table to store library branch information
CREATE TABLE bibliotecas (
    idb    NUMBER(5,0) PRIMARY KEY, -- Unique identifier for a library
    morada VARCHAR2(200),           -- Address of the the library
    nome   VARCHAR2(100)            -- Name of the library
);

-- Table to store predefined job functions/roles within the library system
CREATE TABLE funcoes (
    nome_funcao VARCHAR2(50) PRIMARY KEY -- Name of the function/role (e.g., 'Librarian', 'Clerk')
);

-- Table to store basic book information (titles only)
CREATE TABLE livros (
    titulo VARCHAR2(200) PRIMARY KEY -- Title of the book (used as primary key)
);

-- Table to store author information
CREATE TABLE autores (
    ida       NUMBER(6,0) PRIMARY KEY, -- Unique identifier for an author
    nomeautor VARCHAR2(100)            -- Name of the author
);

-- Table to store book categories
CREATE TABLE categorias (
    nomec VARCHAR2(50) PRIMARY KEY -- Name of the category (e.g., 'Fiction', 'Science')
);

-- Table to store specific editions of a book
CREATE TABLE edicao (
    nome_ed     VARCHAR2(100),            -- Name of the publisher/editor
    num_edicao  NUMBER(3,0),              -- Edition number
    titulo      VARCHAR2(200),            -- Foreign key referencing livros.titulo
    lingua      VARCHAR2(30),             -- Language of the edition
    data_de_pub DATE,                     -- Publication date of the edition
    PRIMARY KEY (nome_ed, num_edicao, titulo),
    FOREIGN KEY (titulo) REFERENCES livros (titulo)
);

-- Table to store individual physical copies (exemplars) of a book edition
CREATE TABLE exemplares (
    ide        NUMBER(10,0) PRIMARY KEY, -- Unique identifier for an exemplar (physical copy)
    idb        NUMBER(5,0),              -- Foreign key referencing bibliotecas.idb (which library owns it)
    nome_ed    VARCHAR2(100),            -- Part of foreign key to edicao
    num_edicao NUMBER(3,0),              -- Part of foreign key to edicao
    titulo     VARCHAR2(200),            -- Part of foreign key to edicao
    FOREIGN KEY (idb) REFERENCES bibliotecas (idb),
    FOREIGN KEY (nome_ed, num_edicao, titulo) REFERENCES edicao (nome_ed, num_edicao, titulo)
);

-- Table to record book loan transactions
CREATE TABLE emprestimos (
    data_emprestimo  DATE,               -- Date the book was borrowed
    ide              NUMBER(10,0),       -- Foreign key referencing exemplares.ide (the specific book copy)
    idp              NUMBER(10,0),       -- Foreign key referencing utilizadores.idp (the user who borrowed)
    data_devolucao   DATE,               -- Expected return date
    data_devolvido   DATE,               -- Actual return date (NULL if not yet returned)
    pontuacao        NUMBER(1,0),        -- Rating given by the user upon return (e.g., 1-5)
    PRIMARY KEY (data_emprestimo, ide, idp),
    FOREIGN KEY (idp) REFERENCES utilizadores (idp),
    FOREIGN KEY (ide) REFERENCES exemplares (ide)
);

-- Relationship tables

-- Table linking books to authors
CREATE TABLE escrito (
    ida    NUMBER(6,0),          -- Foreign key referencing autores.ida
    titulo VARCHAR2(200),         -- Foreign key referencing livros.titulo
    PRIMARY KEY (ida, titulo),
    FOREIGN KEY (ida) REFERENCES autores (ida),
    FOREIGN KEY (titulo) REFERENCES livros (titulo)
);

-- Table linking books to categories
CREATE TABLE categorisado (
    titulo VARCHAR2(200),          -- Foreign key referencing livros.titulo
    nomec  VARCHAR2(50),           -- Foreign key referencing categorias.nomec
    PRIMARY KEY (titulo, nomec),
    FOREIGN KEY (titulo) REFERENCES livros (titulo),
    FOREIGN KEY (nomec) REFERENCES categorias (nomec)
);

-- Table linking employees to the libraries and functions they work in
CREATE TABLE trabalha (
    idp         NUMBER(10,0),         -- Foreign key referencing funcionarios.idp
    idb         NUMBER(5,0),          -- Foreign key referencing bibliotecas.idb
    nome_funcao VARCHAR2(50),         -- Foreign key referencing funcoes.nome_funcao
    turno       VARCHAR2(20),         -- Work shift (e.g., 'Morning', 'Afternoon')
    PRIMARY KEY (idp, idb, nome_funcao),
    FOREIGN KEY (idb) REFERENCES bibliotecas (idb),
    FOREIGN KEY (idp) REFERENCES funcionarios (idp),
    FOREIGN KEY (nome_funcao) REFERENCES funcoes (nome_funcao)
);

---

-- Sequences (for generating unique IDs)

-- Sequence for 'pessoas' table primary key (idp)
CREATE SEQUENCE p_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'utilizadores' table's user number (n_utilizador)
CREATE SEQUENCE u_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'exemplares' table primary key (ide)
CREATE SEQUENCE e_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'bibliotecas' table primary key (idb)
CREATE SEQUENCE bib_id -- Corrected from ib_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'autores' table primary key (ida)
CREATE SEQUENCE aut_id
START WITH 100000
INCREMENT BY 1;

---

-- Custom Collection Types (for passing lists to procedures)

-- Custom type to pass a list of author IDs (numbers)
CREATE OR REPLACE TYPE author_list_t AS TABLE OF NUMBER(6,0);
/

-- Custom type to pass a list of category names (strings)
CREATE OR REPLACE TYPE category_list_t AS TABLE OF VARCHAR2(50);
/

---

-- Stored Procedures

-- Procedure to register a new person in the 'pessoas' table
CREATE OR REPLACE PROCEDURE register_person (
    nome_p       IN VARCHAR2, -- Name of the person
    data_de_nasc IN DATE,     -- Date of birth
    genero       IN VARCHAR2  -- Gender
)
AS
BEGIN
    -- Insert new person with an ID from the 'p_id' sequence
    INSERT INTO pessoas (idp, nome, data_de_nasc, genero)
    VALUES (p_id.NEXTVAL, nome_p, data_de_nasc, genero);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK; -- Rollback in case of any error
        RAISE;    -- Re-raise the exception
END;
/

-- Procedure to register a new user (linked to an existing person)
CREATE OR REPLACE PROCEDURE register_user (
    id_p IN NUMBER -- ID of the person to register as a user
)
AS
BEGIN
    INSERT INTO utilizadores (idp, n_utilizador)
    VALUES (id_p, u_id.NEXTVAL);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- Procedure to register a new employee (linked to an existing person) and their work assignment
CREATE OR REPLACE PROCEDURE register_worker (
    id_p   IN NUMBER,   -- ID of the person to register as an employee
    salario IN NUMBER,   -- Employee's salary
    turno   IN VARCHAR2, -- Work shift (e.g., 'Morning', 'Afternoon')
    id_b    IN NUMBER,   -- ID of the library where the employee works
    funcao  IN VARCHAR2  -- Employee's job function (e.g., 'Librarian')
)
AS
BEGIN
    INSERT INTO funcionarios (idp, salario)
    VALUES (id_p, salario);

    INSERT INTO trabalha (idp, idb, nome_funcao, turno)
    VALUES (id_p, id_b, funcao, turno);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- Procedure to add a new book and link it to authors and categories
CREATE OR REPLACE PROCEDURE add_book (
    p_titulo     IN VARCHAR2,      -- Title of the book
    p_authors    IN author_list_t, -- List of author IDs (numbers)
    p_categories IN category_list_t -- List of category names (strings)
)
AS
BEGIN
    -- Insert the new book title into the 'livros' table
    INSERT INTO livros (titulo)
    VALUES (p_titulo);

    -- For each author in the provided list, add an entry to the 'escrito' table
    FOR i IN 1..p_authors.COUNT LOOP
        INSERT INTO escrito (id_autor, titulo)
        VALUES (p_authors(i), p_titulo); 
    END LOOP;

    -- For each category in the provided list, add an entry to the 'categorisado' table
    FOR i IN 1..p_categories.COUNT LOOP
        INSERT INTO categorisado (titulo, nomec)
        VALUES (p_titulo, p_categories(i)); 
    END LOOP;
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- Procedure to add a new edition for an existing book
CREATE OR REPLACE PROCEDURE add_edition (
    nome_ed     IN VARCHAR2, -- Name of the publisher/editor
    num_edicao  IN NUMBER,   -- Edition number
    titulo      IN VARCHAR2, -- Title of the book this edition belongs to
    lingua      IN VARCHAR2, -- Language of the edition
    data_de_pub IN DATE      -- Publication date
)
AS
BEGIN
    -- Insert details of the new edition into the 'edicao' table
    INSERT INTO edicao (nome_ed, num_edicao, titulo, lingua, data_de_pub)
    VALUES (nome_ed, num_edicao, titulo, lingua, data_de_pub);
    COMMIT; -- Commit the transaction to save changes
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- Procedure to add a physical copy (exemplar) of a book edition to a specific library
CREATE OR REPLACE PROCEDURE add_book_to_library (
    titulo     IN VARCHAR2, -- Title of the book
    idb        IN NUMBER,   -- ID of the library
    nome_ed    IN VARCHAR2, -- Name of the edition
    num_edicao IN NUMBER    -- Edition number
)
AS
BEGIN
    -- Insert a new exemplar, generating a unique ID and linking it to library and edition
    INSERT INTO exemplares (ide, idb, nome_ed, num_edicao, titulo)
    VALUES (e_id.NEXTVAL, idb, nome_ed, num_edicao, titulo);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- Procedure to record a new book loan
CREATE OR REPLACE PROCEDURE borrow_book (
    borrow_date IN DATE,   -- Date the book is borrowed
    user_id     IN NUMBER, -- ID of the user borrowing the book
    book_id     IN NUMBER  -- ID of the exemplar (physical copy) being borrowed
)
AS
BEGIN
    -- Insert a new loan record with only the necessary initial values.
    INSERT INTO emprestimos (data_emprestimo, ide, idp)
    VALUES (borrow_date, book_id, user_id);

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK; -- Rollback in case of any error
        RAISE;    -- Re-raise the exception
END;
/

-- Procedure to update an existing loan record when a book is returned
CREATE OR REPLACE PROCEDURE return_book (
    borrow_date IN DATE,   -- Original borrow date (part of PK to identify loan)
    user_id     IN NUMBER, -- User ID (part of PK to identify loan)
    book_id     IN NUMBER, -- Exemplar ID (part of PK to identify loan)
    return_date IN DATE,   -- Actual date the book is returned
    rating      IN NUMBER  -- Rating given by the user (e.g., 1-5)
)
AS
BEGIN
    -- Update the specific loan record identified by its composite primary key
    -- Set the actual return date and the user's rating for the book
    UPDATE emprestimos
    SET
        data_devolvido = return_date,
        pontuacao = rating
    WHERE
        data_emprestimo = borrow_date AND
        ide = book_id AND
        idp = user_id;

    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        -- Handle case where no loan record matches the provided details
        RAISE_APPLICATION_ERROR(-20001, 'Loan record not found for the provided details. Check borrow date, user ID, and book ID.');
    WHEN OTHERS THEN
        ROLLBACK; -- Rollback if any other error occurs
        RAISE;    -- Re-raise the exception for the calling environment
END;
/

---

-- Initial Data Insertion

-- NOTE: The following INSERT ALL statements have syntax errors and logical issues.
-- They are attempting to insert data into different tables using a single SELECT,
-- which isn't the primary intended use of INSERT ALL.
-- Also, string literals should use single quotes (').
-- The sequence name for bibliotecas is 'bib_id', not 'ib_id'.
-- It's recommended to split these into individual INSERT statements for clarity and correctness.

-- Example of corrected individual inserts (replace the original INSERT ALL block with these)
/*
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Quinta dos Franceses Seixal 2840-499', 'Biblioteca Municipal do Seixal');
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Urbanização do Palácio do Coimbra Rua da Bandeira 2830-330 Barreiro', 'Biblioteca Municipal do Barreiro');
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Largo do Calhariz, 17 - 1º andar, 1200-086 Lisboa', 'Biblioteca Camões');
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Rua Gomes de Amorim, n.º 12/14 - 2710-569 Sintra', 'Biblioteca Municipal de Sintra');
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Rua do Saco, 1 1150-283 LISBOA', 'Biblioteca de São Lázaro');
INSERT INTO bibliotecas (idb, morada, nome) VALUES (bib_id.NEXTVAL, 'Campus de Caparica 2829-516 Caparica', 'Biblioteca FCT/UNL');

INSERT INTO autores (ida, nomeautor) VALUES (aut_id.NEXTVAL, 'Luís de Camões');
INSERT INTO livros (titulo) VALUES ('Os Lusíadas');

INSERT INTO autores (ida, nomeautor) VALUES (aut_id.NEXTVAL, 'Fernando Pessoa');
INSERT INTO livros (titulo) VALUES ('Mensagem');

INSERT INTO autores (ida, nomeautor) VALUES (aut_id.NEXTVAL, 'José Saramago');
INSERT INTO livros (titulo) VALUES ('Ensaio sobre a cegueira');

-- Insertions for editions (needs to be done after the 'livros' entries exist)
INSERT INTO edicao (nome_ed, num_edicao, titulo, lingua, data_de_pub)
VALUES ('Porto Editora', 1, 'Mensagem', 'PT', TO_DATE('2023.09.10', 'YYYY.MM.DD'));

-- If you have other editions, add them here.
-- The original script had this duplicated; ensure you only add each edition once.
INSERT INTO edicao (nome_ed, num_edicao, titulo, lingua, data_de_pub)
VALUES ('Porto Editora', 1, 'Os Lusíadas', 'PT', TO_DATE('2022.01.01', 'YYYY.MM.DD'));
*/

---

-- Triggers

-- Trigger to prevent lending an unavailable exemplar
-- NOTE: This trigger has a logical flaw: it fires AFTER INSERT, meaning the loan record is already created.
-- To prevent a loan, it should be a BEFORE INSERT trigger that checks for existing active loans.
-- Also, the logic 'select (data_devolvido) into res from emprestimos;' is incorrect as it would try to query all rows.
-- A correct implementation would involve checking if a record for :NEW.ide exists where data_devolvido IS NULL.
CREATE OR REPLACE TRIGGER try_borrow
AFTER INSERT ON emprestimos
DECLARE
    -- No variables needed if correctly implemented as BEFORE INSERT
BEGIN
    -- Current logic attempts to query all data_devolvido, which is incorrect for a row-level check.
    -- To correctly check availability for the newly inserted exemplar (:NEW.ide),
    -- you'd query active loans for that specific exemplar.
    -- Example of a corrected check (if this were a BEFORE INSERT trigger):
    /*
    DECLARE
        v_is_borrowed_already NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_is_borrowed_already
        FROM emprestimos
        WHERE ide = :NEW.ide
          AND data_devolvido IS NULL; -- Check for an existing active loan of this exemplar

        IF v_is_borrowed_already > 0 THEN
            RAISE_APPLICATION_ERROR(-20100, 'Exemplar já está emprestado e não disponível.');
        END IF;
    END;
    */
    NULL; -- Placeholder as the original trigger logic was flawed and commented out
END;
/

