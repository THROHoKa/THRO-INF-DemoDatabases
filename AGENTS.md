# DemoDatabases

These Microsoft SQL Server projects are teaching examples. Give each new database its own folder, following the layout of the existing projects. Use German in chat with the project owner. Write project files and deliverable text in English, including documentation, teaching material, SQL identifiers, comments, and descriptive sample values. Keep proper names and original film and product titles as recorded.

## Setup and sample data

- Keep each project self-contained. Run its single setup script before its query files. For BikeStores, run BikeStore.sql.
- For new projects, put the table definitions and demo inserts in one setup script. Make it safe to rerun as a demo reset by dropping existing tables in dependency order, recreating them, and loading the data again. Keep foreign keys, composite keys, and nullability consistent with the modeled relationships.
- Include both matching and missing relationships so LEFT JOIN examples show the difference between a match, a NULL value, and a missing row. Use positive cases for relational division as well as examples that intentionally return no rows.
- Preserve the original four Movies lecture examples. Preserve the existing customer IDs in the reduced BikeStores dataset so orders and order lines retain their correct references.

## Teaching queries

- In `Basic SQL Queries.sql`, start with a few single-table SELECTs that demonstrate simple string or numeric expressions. Follow with two-source joins, three-source joins, and a self-join where it fits. Select readable columns for join results. Show keys when the exercise is about the key itself.
- In `Advanced SQL Queries.sql`, cover single-table grouping, aggregation over joins, nested aggregation, and LEFT JOIN. Use recursive CTEs where the schema has a useful hierarchy or graph. The existing recursion examples are the BikeStores employee hierarchy and the Zoo predator–prey graph.
- For relational division, use two EXCEPT operations. Put the required values directly in a VALUES expression when it makes the set operation easier to see. Use the existing `Divisions SQL.sql` files in BikeStores, Students, and Movies. Use `Division SQL Queries.sql` and `Division SQL Queries_task.sql` for the Addresses and Zoo division exercises. Keep the Zoo recursion exercise in `Recursion SQL Queries.sql` and `Recursion SQL Queries_task.sql`.
- Keep the solution in the original query file. Add an English exercise prompt as a comment above each query and the expected demo result as comments below it. Pair each solution file with a file whose name ends in `_task.sql`. Keep the same exercise prompts and order in the task file. Provide space to write SQL and put the full expected demo result in comments directly below each exercise. Keep solution queries in the worked solution file. Setup, load, and drop scripts are outside this exercise pairing.
- Verify that the queries run against the intended demo data and show the cases described in the prompts. State whether they were run on SQL Server or checked with a T-SQL parser and a compatibility test.
## DbGate browser lab

- Keep the installer in build.ps1, build.sh, compose.yaml, and scripts/. Database folders are discovered by their same-named setup files.
- Put USE [DatabaseName]; before exercises and solution queries. Task files may contain that database-selection statement, and have no solution queries.
- Keep .env and the optional local installer skill out of Git.
- The portal service hosts the student start page and SQL-fragment quizzes. Grade live SQL results using the read-only quiz login.

## Docker builds on the project owner's Windows computer

This agent environment cannot run or restart the Docker containers in this checkout. After each change that requires a container build or rebuild, give the project owner the full copyable PowerShell command below so they can run it on their computer. Use the same handoff when the owner asks for a rebuild. Record whether the owner has confirmed the run before describing the containers as rebuilt.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File 'C:\Users\hoka416\LRZ Sync+Share\( Home )\0__DB-INF\DemoDatabases\build.ps1'
```
