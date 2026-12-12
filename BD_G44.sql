-- Drop tables if they exist (with cascade constraints to handle dependencies)
drop table escrito cascade constraints;
drop table categorisado cascade constraints;
drop table trabalha cascade constraints;
drop table emprestimos cascade constraints;
drop table exemplares cascade constraints;
drop table edicoes cascade constraints;
drop table autores cascade constraints;
drop table categorias cascade constraints;
drop table livros cascade constraints;
drop table funcoes cascade constraints;
drop table utilizadores cascade constraints;
drop table funcionarios cascade constraints;
drop table bibliotecas cascade constraints;
drop table pessoas cascade constraints;

-- Create tables
create table pessoas (
  idp           number(5,0) primary key,
  nome          varchar2(50) not null,
  data_de_nasc  date,
  genero        varchar2(20)
);

create table funcionarios (
  idp           number(5,0) primary key,
  salario       number(5,0) not null, --mensal
  foreign key ( idp ) references pessoas ( idp ) deferrable initially deferred
);

create table utilizadores (
  idp           number(5,0) primary key,
  n_utilizador  number(5,0) unique not null,
  foreign key ( idp ) references pessoas ( idp ) deferrable initially deferred
);

create table bibliotecas (
  idb           number(5,0) primary key,
  morada        varchar2(200) unique not null,
  nome          varchar2(50) not null
);

create table funcoes (
  nome_funcao   varchar2(50) primary key
);

create table livros (
  idl           number(5,0) primary key,
  titulo        varchar2(50) not null
);

create table autores (
  ida           number(6,0) primary key,
  nomeautor     varchar2(50) not null
);

create table categorias (
  nomec         varchar2(50) primary key
);

create table edicoes (
  nome_ed       varchar2(50),-- Name of the publisher/editor
  num_edicao    number(3,0),
  idl           number(5,0),
  lingua        varchar2(20), --pode ser null, livros de imagens
  data_de_pub   date not null,
  primary key ( nome_ed, num_edicao, idl ),
  foreign key ( idl ) references livros ( idl ) deferrable initially deferred
);

create table exemplares (
  ide           number(10,0) primary key,
  idb           number(5,0),
  nome_ed       varchar2(50),
  num_edicao    number(3,0),
  idl           number(5,0),
  foreign key ( idb ) references bibliotecas ( idb ) deferrable initially deferred,
  foreign key ( nome_ed, num_edicao, idl )
    references edicoes ( nome_ed, num_edicao, idl ) deferrable initially deferred
);

create table emprestimos (
  ide             number(10,0),
  idp             number(5,0),
  data_emprestimo date not null,
  data_devolucao  date not null,
  data_devolvido  date default null,
  pontuacao       number(1,0) default null check (pontuacao between 0 and 5),
  primary key ( data_emprestimo, ide ),
  check (data_devolucao - data_emprestimo <= 365),
  check (data_emprestimo < data_devolucao and data_emprestimo < data_devolvido),
  foreign key ( idp ) references utilizadores ( idp ) deferrable initially deferred,
  foreign key ( ide ) references exemplares ( ide ) deferrable initially deferred
);

-- Relationship tables
create table escrito (
  ida           number(6,0),
  idl           number(5,0),
  primary key ( ida, idl ),
  foreign key ( ida ) references autores ( ida ) deferrable initially deferred,
  foreign key ( idl ) references livros ( idl ) deferrable initially deferred
);

create table categorisado (
  idl           number(5,0),
  nomec         varchar2(50),
  primary key ( idl, nomec ),
  foreign key ( idl ) references livros ( idl ) deferrable initially deferred,
  foreign key ( nomec ) references categorias ( nomec ) deferrable initially deferred
);

create table trabalha (
  idp           number(5,0),
  idb           number(5,0),
  nome_funcao   varchar2(50),
  turno         varchar2(20) not null, -- Work shift (e.g. 'Morning', 'Afternoon')
  primary key ( idp, idb, nome_funcao ),
  foreign key ( idb ) references bibliotecas ( idb ) deferrable initially deferred,
  foreign key ( idp ) references funcionarios ( idp ) deferrable initially deferred,
  foreign key ( nome_funcao ) references funcoes ( nome_funcao ) deferrable initially deferred
);

--🔹 Triggers (mantain data integrity)

create or replace trigger trg_book_return
before update on emprestimos
for each row
begin
    if (:new.data_devolvido != :old.data_devolvido and :old.data_devolvido IS NOT NULL) then
        raise_application_error(-20100, 'YOU CANNOT RETURN TWICE.');
    end if;
    if (:new.data_devolvido is NULL and :new.pontuacao IS NOT NULL) then
        raise_application_error(-20200, 'ONLY RATE ONCE BOOK IS RETURNED.');
    end if;
end;
/

create or replace trigger trg_book_borrowing
before insert on emprestimos
for each row
begin
    if (:new.pontuacao is not null or :new.data_devolvido is not null) then
        raise_application_error(-20300, 'YOU CANT GIVE THAT INFO YET.');
    end if;
    
    if (not check_available(:new.ide)) then
        raise_application_error(-20400, 'NOT AVAILABLE.');
    end if;
end;
/


-- 🔹Sequences (for generating unique IDs)
DROP SEQUENCE p_id;
DROP SEQUENCE u_id;
DROP SEQUENCE e_id;
DROP SEQUENCE l_id;
DROP SEQUENCE bib_id;
DROP SEQUENCE aut_id;

-- Sequence for 'pessoas' table primary key (idp)
CREATE SEQUENCE p_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'utilizadores' table's user number (n_utilizador)
CREATE SEQUENCE u_id
START WITH 10000
INCREMENT BY 1;

-- Sequence for 'livros' table primary key (idl)
CREATE SEQUENCE l_id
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

-- 🔹Procedures
-- Custom Collection Types (for passing lists to procedures)

-- Custom type to pass a list of author IDs (numbers)
CREATE OR REPLACE TYPE author_list_t AS TABLE OF NUMBER(6,0);
/

-- Custom type to pass a list of category names (strings)
CREATE OR REPLACE TYPE category_list_t AS TABLE OF VARCHAR2(50);
/

---

-- Stored Procedures

-- register a new person in the 'pessoas' table
CREATE OR REPLACE PROCEDURE register_person 
  (nome_p IN VARCHAR2, data_de_nasc IN DATE, genero IN VARCHAR2)
AS BEGIN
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

-- register a new user (linked to an existing person)
CREATE OR REPLACE PROCEDURE register_user 
  (id_p IN NUMBER)  -- ID of the person to register as a user
AS BEGIN
  INSERT INTO utilizadores (idp, n_utilizador)
  VALUES (id_p, u_id.NEXTVAL);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

CREATE OR REPLACE PROCEDURE register_author (nome_a IN VARCHAR2)
AS BEGIN
  INSERT INTO autores (ida, nomeautor)
  VALUES (aut_id.NEXTVAL, nome_a);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- register a new library
CREATE OR REPLACE PROCEDURE register_library 
  (morada_b IN VARCHAR2, nome_b IN VARCHAR2)
AS BEGIN
  INSERT INTO bibliotecas (idb, morada, nome)
  VALUES (bib_id.NEXTVAL, morada_b, nome_b);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- register a new category
CREATE OR REPLACE PROCEDURE register_category (nome_c IN VARCHAR2)
AS BEGIN
  INSERT INTO categorias (nomec)
  VALUES (nome_c);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

CREATE OR REPLACE PROCEDURE register_funcao (nome_funcao_in IN VARCHAR2)
AS BEGIN
  INSERT INTO funcoes (nome_funcao)
  VALUES (nome_funcao_in);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- register an employee work assignment
CREATE OR REPLACE PROCEDURE register_job 
  (id_p IN NUMBER, id_b IN NUMBER, --library ID
  turno IN VARCHAR2, -- Work shift (e.g., 'Morning', 'Afternoon')
  funcao IN VARCHAR2  --Employee's job function (e.g., 'Librarian')
  )
AS BEGIN
    INSERT INTO trabalha (idp, idb, nome_funcao, turno)
    VALUES (id_p, id_b, funcao, turno);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- add a new book (all books MUST have at least 1 author and category)
CREATE OR REPLACE PROCEDURE add_book (p_titulo IN VARCHAR2, p_authors IN author_list_t, /*List of author IDs*/
  p_categories IN category_list_t /*List of categories*/)
AS p_idl number (5, 0);
BEGIN p_idl := l_id.nextval;
  -- For each author in the provided list, add an entry to the 'escrito' table
  FOR i IN 1..p_authors.COUNT LOOP
      INSERT INTO escrito (ida, idl)
      VALUES (p_authors(i), p_idl); 
  END LOOP;

  -- For each category in the provided list, add an entry to the 'categorisado' table
  FOR i IN 1..p_categories.COUNT LOOP
      INSERT INTO categorisado (idl, nomec)
      VALUES (p_idl, p_categories(i)); 
  END LOOP;
  
  -- Insert the new book title into the 'livros' table
  INSERT INTO livros (titulo, idl)
  VALUES (p_titulo, p_idl);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- register a new employee (n existing person) and their work assignment
CREATE OR REPLACE PROCEDURE register_worker 
  (id_p IN NUMBER, salario IN NUMBER)
AS BEGIN
    INSERT INTO funcionarios (idp, salario)
    VALUES (id_p, salario);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- Procedure to add a new edition for an existing book
CREATE OR REPLACE PROCEDURE add_edition (
  nome_ed IN VARCHAR2, num_edicao IN NUMBER, idl IN NUMBER,
  lingua IN VARCHAR2, data_de_pub IN DATE)
AS
BEGIN
    -- Insert details of the new edition into the 'edicoes' table
    INSERT INTO edicoes (nome_ed, num_edicao, idl, lingua, data_de_pub)
    VALUES (nome_ed, num_edicao, idl, lingua, data_de_pub);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/ 

-- add a physical copy (exemplar) of a book edition to a specific library
CREATE OR REPLACE PROCEDURE add_book_copy 
  ( idl IN NUMBER, idb IN NUMBER, nome_ed IN VARCHAR2, num_edicao IN NUMBER)
AS BEGIN
    -- Insert a new exemplar, generating a unique ID and linking it to library and edition
    INSERT INTO exemplares (ide, idb, nome_ed, num_edicao, idl)
    VALUES (e_id.NEXTVAL, idb, nome_ed, num_edicao, idl);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- Procedure to record a new book loan
CREATE OR REPLACE PROCEDURE borrow_book
  (borrow_date IN DATE, dead_line IN DATE, user_id IN NUMBER, copy_id IN NUMBER)
AS BEGIN
    -- Insert a new loan record with only the necessary initial values.
    INSERT INTO emprestimos (data_emprestimo, data_devolucao, ide, idp)
    VALUES (borrow_date, dead_line, copy_id, user_id);

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- Procedure to update an existing loan record when a book is returned
CREATE OR REPLACE PROCEDURE return_book 
  (borrow_date IN DATE, copy_id IN NUMBER, return_date IN DATE, rating IN NUMBER)
AS BEGIN
    -- Update the specific emprestimo
    -- Set the actual return date and the rating
    UPDATE emprestimos
    SET data_devolvido = return_date, pontuacao = rating
    WHERE data_emprestimo = borrow_date AND ide = copy_id;

    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN -- Handle case where no loan record found
        RAISE_APPLICATION_ERROR(-20001, 'Loan record not found. check the the provided details.');
    WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/

-- 🔹Funcoes
--disponivel when NO in any emprestimo where data_devolvido is null
create or replace view disponibilidades as
    select x.ide,
      case when not exists(select * from emprestimos e 
        where x.ide = e.ide and e.data_devolvido is null)
        then 'Y' else 'N'
      end as disponivel
    from exemplares x;

create or replace function check_available (id in number) return boolean 
is D char(1);
begin
  select disponivel into D 
  from disponibilidades where ide = id;
  return (D = 'Y');
exception
  when NO_DATA_FOUND then 
    return false;
end;
/

create or replace function get_multa (devolucao in date, devolvido in date) return integer
is multa number default 0;
begin
  if (sysdate > devolucao and devolvido is null) then
    multa := (sysdate - devolucao); -- num of days = num of €€€
  end if;
  return trunc(multa);
end;
/

create or replace function get_divida (user_id in number) return integer
is divida integer default 0;
begin
  select sum (get_multa(data_devolucao, data_devolvido)) into divida
  from emprestimos where idp = user_id;
  return divida;
exception
  when NO_DATA_FOUND then 
    return 0;
end;
/

create or replace view avaliacoes as --avaliacao media de cada livro
  with recent_emprestimos as
  --devolucoes mais recente de cada utilizador dum livro (NAO exemplar)... 
    (select idp, idl, max(data_devolvido) as data_devolvido
    from emprestimos natural join exemplares 
    group by idp, idl) --dont group by pontuacao

  select idl, round(avg(pontuacao)) as avaliacao
  from recent_emprestimos natural join exemplares natural join emprestimos
  group by idl;

create or replace function get_avaliacao (livro_idl in NUMBER) return integer
is rating integer default null;
begin
  select avaliacao into rating
  from avaliacoes 
  where idl = livro_idl;
  return rating; -- returns a whole number/ integer
exception
  when NO_DATA_FOUND then
    return null;
end;
/

--ENTER DATA:

--books with authors and categories
begin
  declare lusiadas_idl number(5, 0);
          mensagens_idl number(5, 0);
          ensaio_idl number(5, 0);
  begin
      --books with authors and categories
      register_author('Luís de Camões');
      register_category('Poesia Épica');
      add_book('Os Lusíadas', author_list_t(aut_id.currval), category_list_t('Poesia Épica'));
      lusiadas_idl := l_id.currval;
        
      register_author('Fernando Pessoa');
      register_category('Poesia');
      add_book('Mensagem', author_list_t(aut_id.currval), category_list_t('Poesia'));
      mensagens_idl := l_id.currval;
    
      register_author('José Saramago');
      register_category('Romance');
      add_book('Ensaio sobre a cegueira', author_list_t(aut_id.currval), category_list_t('Romance'));
      ensaio_idl := l_id.currval;
    
      -- edicoes dos livro anteriores
      add_edition('Porto Editora', 3, lusiadas_idl, 'PT', TO_DATE('2023.09.10', 'YYYY.MM.DD'));
      add_edition('Ática', 1, mensagens_idl, 'PT', TO_DATE('2000.05.15', 'YYYY.MM.DD'));
      add_edition('Companhia das Letras', 2, ensaio_idl, 'PT', TO_DATE('1995.03.20', 'YYYY.MM.DD'));
    
      --libraries and there book copies
      register_library('Quinta dos Franceses Seixal 2840-499', 'Biblioteca Municipal do Seixal');
      add_book_copy(lusiadas_idl, bib_id.currval, 'Porto Editora', 3);
    
      register_library('Urbanização do Palácio do Coimbra Rua da Bandeira 2830-330 Barreiro', 'Biblioteca Municipal do Barreiro ');
      add_book_copy(lusiadas_idl, bib_id.currval, 'Porto Editora', 3);
    
      register_library('Largo do Calhariz, 17 - 1º andar, 1200-086 Lisboa', 'Biblioteca Camões');
      add_book_copy(lusiadas_idl, bib_id.currval, 'Porto Editora', 3);
      add_book_copy(mensagens_idl, bib_id.currval, 'Ática', 1);
    
      register_library('Rua Gomes de Amorim, n.º 12/14 - 2710-569 Sintra', 'Biblioteca Municipal de Sintra');
      --library with 2 'identical' copies
      add_book_copy(ensaio_idl, bib_id.currval, 'Companhia das Letras', 2);
      add_book_copy(ensaio_idl, bib_id.currval, 'Companhia das Letras', 2);
    
      register_library('Rua do Saco, 1 1150-283 LISBOA', 'Biblioteca de São Lázaro');
      add_book_copy(mensagens_idl, bib_id.currval, 'Ática', 1);
      add_book_copy(lusiadas_idl, bib_id.currval, 'Porto Editora', 3);
      add_book_copy(ensaio_idl, bib_id.currval, 'Companhia das Letras', 2);
    
      register_library('Campus de Caparica 2829-516 Caparica', 'Biblioteca FCT/UNL');
      add_book_copy(mensagens_idl, bib_id.currval, 'Ática', 1);
      add_book_copy(lusiadas_idl, bib_id.currval, 'Porto Editora', 3);
      add_book_copy(ensaio_idl, bib_id.currval, 'Companhia das Letras', 2);
  end;
  
  -- Registering a people and make them a user
  register_person('Dietrich Bonhoeffer', TO_DATE('1990-05-20', 'YYYY-MM-DD'), 'F');
  register_user(p_id.currval);
  commit;

  register_person('Spider man', TO_DATE('1820-08-23', 'YYYY-MM-DD'), 'unknown');
  register_user(p_id.currval);
  commit;

  register_person('Terry Palalal', TO_DATE('2004-01-30', 'YYYY-MM-DD'), 'M');
  register_user(p_id.currval);
  commit;
  
  register_person('Aristides de Sousa Mendes', TO_DATE('1885-07-19', 'YYYY-MM-DD'), 'M');
  register_user(p_id.currval);
  commit;
  
  -- Registering a worker
  register_person('Rodrick Hefley', TO_DATE('1985-11-10', 'YYYY-MM-DD'), 'M');
  register_worker(p_id.currval, 1200);
  register_funcao ('Librarian');
  declare idb_seixal number;
  begin
      select idb into idb_seixal FROM bibliotecas WHERE nome = 'Biblioteca Municipal do Seixal';
      register_job(p_id.currval, idb_seixal, 'Morning', 'Librarian');
      commit;
  end;
end;
/

