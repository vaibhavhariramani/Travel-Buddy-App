# Security Policy

## Supported versions

Only the latest release receives security fixes.

## Reporting a vulnerability

Please **do not open a public issue**. Use GitHub's [private vulnerability reporting](https://github.com/vaibhavhariramani/Travel-Buddy-App/security/advisories/new) instead. You will get a reply within a week, and a fix or mitigation as soon as possible.

## Data handling

Travel Buddy keeps all trip data on the device in local storage. It has no backend and no analytics. The only network call is the optional exchange-rate lookup to `api.frankfurter.dev`, which sends just a currency code.
