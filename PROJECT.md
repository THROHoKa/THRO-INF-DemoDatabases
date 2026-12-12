# DemoDatabases Project

DemoDatabases provides SQL Server teaching databases, downloadable SQL exercises, the DbGate client, and interactive SQL Lab quizzes.

## Lecture slides

- [THRO-INF-Material](https://github.com/THROHoKa/THRO-INF-Material) is the slide source. SQL Lab defaults to its `main` branch. Slide authors work in that repository.
- Each deck lives at `slides/<id>/index.html` in the source. Its stable folder ID matches the `id` in the ordered `slides/slides.json` manifest. The `title` in each entry is the label shown in SQL Lab. Relative paths to deck assets and shared files under `slides/` work in the published copy.
- The Compose slides service imports the first copy and keeps it in the `slides-data` volume. Published HTML opens on a separate local origin, which defaults to `http://127.0.0.1:8090`.
- The **Update Slides** button and host scripts use the same SQL Lab endpoint, `POST /api/slides/update`. `GET /api/slides` reports progress and the active revision. After a successful download and validation, the service switches to the new revision. A failed update preserves the currently installed slides.
- See the [startup and update instructions](README.md#5-open-and-update-lecture-slides) and the [implementation plan](docs/superpowers/plans/2026-12-12-lecture-slides.md).
