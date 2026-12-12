# Library Management Database — Oracle SQL & PL/SQL

A relational database for a multi-branch public library: catalogue, authors,
categories, editions and physical copies, members and staff, loan history,
ratings, fines and availability.

The schema is pure Oracle SQL/PL/SQL and is exercised through SQL*Plus scripts;
the ER diagram is included as an editable draw.io file.

## Technical highlights

- **14-table schema** covering people (shared identity for members and staff),
  libraries, job functions, books, authors, categories, editions, copies, loans,
  authorship/categorisation relations and staff assignments.
- **Integrity by construction** — primary keys, foreign keys (some declared
  `DEFERRABLE INITIALLY DEFERRED` to allow ordered bulk loads), `NOT NULL` and
  uniqueness constraints.
- **Sequences** (`p_id`, `u_id`, `e_id`, `l_id`, `bib_id`, `aut_id`) generate
  surrogate keys without racing on `MAX(id)`.
- **Stored procedures** encapsulate operations: registering people/members/staff
  and functions, adding books/editions/copies, borrowing and returning.
- **Triggers enforce business rules** that constraints alone cannot express:
  a copy cannot be borrowed while on loan, a loan cannot be returned twice, and a
  book cannot be rated before it is returned.
- **Views and functions** expose derived state: `disponibilidades` (per-copy
  availability), `avaliacoes` (average rating per title), `check_available`,
  `get_multa` / `get_divida` (overdue fines) and `get_avaliacao`.
- **Seed data** for several libraries, books, authors, members and staff, so the
  schema can be queried immediately after loading.

## Repository layout

```
BD_G44.sql        full build: schema, sequences, triggers, views,
                  procedures/functions and sample data
Creation.sql      earlier schema/procedure iteration
test.sql          standalone procedure prototype used while iterating
er-diagram.drawio entity-relationship diagram (draw.io)
```

`BD_G44.sql` is the script to run; it is the most complete version. The other
files are kept to show the design iterations.

## Build and run

Requires Oracle Database 18c or newer (PL/SQL, sequences, triggers) and a client
such as SQL*Plus or SQLcl.

```sql
sqlplus <user>/<password>@<host>:<port>/<service>
SQL> @BD_G44.sql
```

The application layer (Oracle APEX) that was part of the coursework is not
included here; this repository is the database and PL/SQL layer.

## Coursework

Originally developed for the Databases course (BD 24/25) at FCT-NOVA, Group 44.
