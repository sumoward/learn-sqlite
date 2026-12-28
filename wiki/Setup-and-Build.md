# Setup and build

There is nothing to compile.

## Requirements

- SQLite **3.38 or newer**, the `sqlite3` command (`sqlite3 --version`).
  On Arch/Omarchy: `sudo pacman -S sqlite`. On Ubuntu 24.04:
  `sudo apt install sqlite3`. Ubuntu 22.04 ships 3.37, which is too old.
- A POSIX shell.
- Python 3, only for the tests.

## Run the ledger

```sh
./bin/kidsinc-ledger init      # create, or upgrade, kidsinc.db
./bin/kidsinc-ledger seed      # sample data, into an empty ledger
./bin/kidsinc-ledger reports
./bin/kidsinc-ledger report shortfall_explainer
./bin/kidsinc-ledger shell
./examples/demo.sh             # everything, on a scratch database
```

`KIDSINC_DB=/path/to.db` chooses another database.

## Run the lessons

```sh
sqlite3 -box :memory: < lessons/01-tables-select-and-null.sql
```

## Test

```sh
python3 -m unittest discover -s tests -v
```

Python links its own copy of SQLite, which must also be 3.38 or newer:
`python3 -c "import sqlite3; print(sqlite3.sqlite_version)"`.

CI is defined in [ci.yml](https://github.com/sumoward/learn-sqlite/blob/master/.github/workflows/ci.yml).

## Back up

Do not copy `kidsinc.db` alone while it is in use, since recent writes may
still be in the `-wal` file. Use `sqlite3 kidsinc.db ".backup copy.db"`.
