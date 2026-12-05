# Session QA — Crime/Risk Instant Actions

**Status:** Automated slice coverage complete; manual UI inspection pending
**Date:** October 19, 2026

| Area | Coverage |
| --- | --- |
| Catalog | Five operation definitions, distinct heat/failure profiles, legal severity, and age gates |
| Access | Three petty actions at 14; financial actions at 18; existing advanced organization gates |
| Execution | Fixed seed outcome parity and one operation per year |
| Fallout | Family discovery without a police case; formula lower/upper clamp |
| Recording | Stable action key in `HistoryEntry` and crime-domain playtest source |
| Full CrimePathTests | 48/48 passed |
| Full unit target | 336/349 passed; 13 failures outside `CriminalPathTests` in replay, age-up, action-registry, and asset/migration suites |
| Manual UI | Crime console density, locked age gates, headlines, and late-game layout not manually inspected |
