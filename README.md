# DemoDatabases

Practice Microsoft T-SQL with six sample databases. The SQL Lab start page links to DbGate, downloadable SQL exercises, and quizzes on Students, BikeStore, Zoo, Animals, and Addresses.

## 1. Get the files

Clone [THRO-INF-Databases](https://github.com/THROHoKa/THRO-INF-Databases) or choose **Code → Download ZIP** on GitHub and unzip it. Open a terminal in the folder containing `compose.yaml`, `build.ps1`, and `build.sh`.

For Git users:

```sh
git clone https://github.com/THROHoKa/THRO-INF-Databases.git
cd THRO-INF-Databases
```

## 2. Start the lab

| System | Run from the project folder |
| --- | --- |
| Windows PowerShell | `.\build.ps1` |
| Windows PowerShell alternative | `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File 'C:\Users\hoka416\LRZ Sync+Share\( Home )\0__DB-INF\DemoDatabases\build.ps1'` |
| macOS Terminal | `bash ./build.sh` |
| Linux terminal | `bash ./build.sh` |

- **Windows.** The script checks WSL 2 and Docker Desktop. If it asks for administrator rights to install WSL, reopen PowerShell as Administrator and run it again. Restart Windows if WSL requests it. On Docker Desktop's first launch, finish the setup prompts and use Linux containers. Run the build again if Desktop was still starting. [Docker Desktop and WSL 2](https://docs.docker.com/desktop/features/wsl/)
- **macOS.** The script checks Docker Desktop and installs it if needed. Finish any macOS or Docker Desktop prompts. On Apple Silicon, the build tries the official SQL Server image in x86-64 emulation. Microsoft does not support this configuration. If SQL Server fails to start on Arm, use an x86-64 machine for the lab. [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/) · [SQL Server architecture requirements](https://learn.microsoft.com/en-us/sql/linux/quickstart-install-connect-docker)
- **Linux.** The script checks Docker Engine and Compose, then installs missing components on supported distributions. It may ask for your `sudo` password. An existing rootless Docker installation works when its local engine and Compose plugin are running. [Docker Engine installation](https://docs.docker.com/get-docker/engine/)

If Windows reports that scripts are disabled, use `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\build.ps1` from the project folder. This setting applies only to that PowerShell process. If your school enforces a Group Policy or the ZIP download has marked the script as downloaded, follow your school's instructions or clone from Git. [Microsoft PowerShell execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies)

The first run downloads the official Microsoft SQL Server 2022 and DbGate Community images, builds the start page, and loads the databases. Wait for the **Open the SQL Lab at** message.

## 3. Use your browser

Open [SQL Lab](http://127.0.0.1:8080) or the address printed by the build. Click **Open DbGate** to reach the preconfigured database tool. In DbGate, expand **Demo databases (SQL Server)** and select the database for your exercise.

- For an interactive quiz, choose a unit on the start page. Complete only the missing fragment. SQL errors and result mismatches leave you on the same question. You earn one point for each correct answer, and completing a quiz displays **Passed** and your score on the start page.
- **Exercises** lists the `_task.sql` exercise files, with space to write answers and the expected results in the comments. **SQL Files** lists the worked solutions and other SQL scripts by database. In either section, click a file name to open it in DbGate with the database selected, or use the **Download** button to save the original file. [DbGate SQL editor](https://docs.dbgate.io/dbgate/sql-and-queries/sql-editor/index.html)

The default [DbGate address](http://127.0.0.1:3000) and the SQL Lab address are local to your computer. If a port is already in use, add `LAB_PORT=8081` or `DBGATE_PORT=3001` to the generated `.env` and rerun the build.

## 4. Connect with a desktop SQL client

The normal lab start publishes SQL Server on `127.0.0.1:14330` on your computer. When updating an existing lab, run the usual build again to apply the port mapping and keep your database volume.

Create a **Microsoft SQL Server** connection in SSMS, DBeaver, or another SQL client.

| Setting | Value |
| --- | --- |
| Server in SSMS | `tcp:127.0.0.1,14330` |
| Host and port in clients with separate fields | Host `127.0.0.1`, port `14330` |
| Authentication | SQL Server Authentication |
| User | `sa` |
| Password | The value of `DEMO_SQL_PASSWORD` in this checkout's generated `.env` |
| Database | The database for your exercise, for example `Students` or `Flights` |
| Encryption | Enabled. Turn on **Trust server certificate** for this local lab. |

If port `14330` is busy, add `SQL_PORT=14331` to `.env`, rerun the build, and use that port in your client. If you previously added this mapping to `compose.override.yaml`, remove that entry from the override. Run `docker compose port mssql 1433` to see the active host address and port, and `SELECT DB_NAME() AS CurrentDatabase;` in your SQL client to check the selected database.

If you are on a different computer and have SSH access to the Docker host, forward the port from that computer with `ssh -L 127.0.0.1:14330:127.0.0.1:14330 user@docker-host`. Replace `user@docker-host` with your SSH login, keep the SSH session open, and use the same local client settings. If you set a different `SQL_PORT` on the host, use it for the second port in the SSH command.

## 5. Open and update lecture slides

The normal lab start downloads the first copy from [THRO-INF-Material](https://github.com/THROHoKa/THRO-INF-Material). Open **Lecture slides** on the SQL Lab start page and choose a chapter. The slides open in a separate tab and the installed copy stays available offline.

Click **Update Slides** to check for a newer Git revision. The lab displays the active revision and keeps it available while downloading and checking the new files. If the download or validation fails, the current copy remains available.

The slides use `127.0.0.1:8090` by default. If that port is in use, add `SLIDES_PORT=8092` to `.env` and rerun the build. Set `SLIDES_REPOSITORY_URL` and `SLIDES_REF` in `.env` to change the source or branch. The default branch is `main`. Set `SLIDES_REPOSITORY_URL=` to disable updates from Git. The volume named `slides-data` stores the published copies.

For authors, add each deck at `slides/<id>/index.html`. Use a stable folder ID and relative asset links. Register the deck in `slides/slides.json`, whose order controls the lab list.

```json
[
  { "id": "01_Introduction", "title": "Chapter 1 – Introduction" },
  { "id": "02_Relational_Algebra", "title": "Chapter 2 – Relational models and relational algebra" }
]
```

Scripts on the Docker host can trigger the same action and check its status. Replace `8080` in both the URL and the `Origin` header if the lab uses another port.

```sh
curl -X POST http://127.0.0.1:8080/api/slides/update \
  -H 'Origin: http://127.0.0.1:8080' \
  -H 'Content-Type: application/json' --data '{}'
curl http://127.0.0.1:8080/api/slides
```

PowerShell equivalent:

```powershell
Invoke-RestMethod http://127.0.0.1:8080/api/slides/update -Method Post -Headers @{Origin='http://127.0.0.1:8080'} -ContentType 'application/json' -Body '{}'
Invoke-RestMethod http://127.0.0.1:8080/api/slides
```

The POST returns HTTP `202` while the refresh runs. Poll the status until `state` is `idle`, then check `active.revision` and `lastError`.

### Run the SQL exercise in the slides

Open the **SQL Test** deck from **Lecture slides** and use its **Run** button. The viewer sends the query to the lab and displays the returned rows. The editor accepts a single read-only SELECT on `dbo.Animal` and `dbo.Relishes`. It lists up to 100 rows. The lesson uses the live Zoo teaching database.

## Stop, resume, or check the setup

Run `docker compose stop` from the project folder to stop the lab. Run the build again to resume. The database volume preserves your work, and the loader skips completed imports. Keep the generated `.env` with this checkout because it contains local credentials. Quiz progress stays in the browser you used.

To check prerequisites without starting or installing anything, use `.\build.ps1 -CheckOnly` on Windows or `bash ./build.sh --check` on macOS and Linux.

## For agents and automation

Start in the repository root. Check the host with `.\build.ps1 -CheckOnly` or `bash ./build.sh --check`. When setup is authorized, run the matching build without the check flag. For a Windows restart request or a Docker Desktop first-run prompt, wait for the user to finish it, then rerun the same command.

Treat the build's exit status as authoritative. A successful build also prints the browser address, shows that SQL Server, DbGate, and the lab are healthy, and reports which datasets were loaded or already present. If setup fails, report the failing command or service. Keep `.env` out of logs and preserve the Docker volumes. To add a database, use one same-named setup file in its own folder, for example `Library/Library.sql`; the loader discovers it automatically.

## Data sources

The BikeStore setup includes the original attribution to SQL Server Tutorial. The Movies project retains the original lecture examples and includes an IMDb-derived selection. Information courtesy of IMDb (https://www.imdb.com). Used with permission. [IMDb dataset documentation](https://developer.imdb.com/non-commercial-datasets/)
