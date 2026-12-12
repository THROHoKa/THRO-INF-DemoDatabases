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
- For a file exercise, download a `_task.sql` file and paste it into DbGate's query editor. Write answers below the comments. Run the whole script so its `USE` statement selects the database. If you run only a selection, choose the correct database in DbGate first. The matching file without `_task` is the worked solution. [DbGate SQL editor](https://docs.dbgate.io/dbgate/sql-and-queries/sql-editor/index.html)

The default [DbGate address](http://127.0.0.1:3000) and the SQL Lab address are local to your computer. If a port is already in use, add `LAB_PORT=8081` or `DBGATE_PORT=3001` to the generated `.env` and rerun the build.

## Stop, resume, or check the setup

Run `docker compose stop` from the project folder to stop the lab. Run the build again to resume. The database volume preserves your work, and the loader skips completed imports. Keep the generated `.env` with this checkout because it contains local credentials. Quiz progress stays in the browser you used.

To check prerequisites without starting or installing anything, use `.\build.ps1 -CheckOnly` on Windows or `bash ./build.sh --check` on macOS and Linux.

## For agents and automation

Start in the repository root. Check the host with `.\build.ps1 -CheckOnly` or `bash ./build.sh --check`. When setup is authorized, run the matching build without the check flag. For a Windows restart request or a Docker Desktop first-run prompt, wait for the user to finish it, then rerun the same command.

Treat the build's exit status as authoritative. A successful build also prints the browser address, shows that SQL Server, DbGate, and the lab are healthy, and reports which datasets were loaded or already present. If setup fails, report the failing command or service. Keep `.env` out of logs and preserve the Docker volumes. To add a database, use one same-named setup file in its own folder, for example `Library/Library.sql`; the loader discovers it automatically.

## Data sources

The BikeStore setup includes the original attribution to SQL Server Tutorial. The Movies project retains the original lecture examples and includes an IMDb-derived selection. Information courtesy of IMDb (https://www.imdb.com). Used with permission. [IMDb dataset documentation](https://developer.imdb.com/non-commercial-datasets/)
