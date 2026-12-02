# Contributing

Thank you for improving Network Radar Suite.

## Before contributing

- Read `AUTHORIZED_USE.md`, `SECURITY.md`, and `CODE_OF_CONDUCT.md`.
- Open an issue before large, behavior-changing, or dependency-heavy work.
- Keep changes portable across supported Kali Linux and Debian releases.
- Do not add private captures, credentials, personal paths, or real network
  identifiers to code, tests, documentation, or issue reports.

## Development

1. Create a focused branch from the current default branch.
2. Make the smallest coherent change and update relevant documentation.
3. Use reserved examples such as `example.test`, `192.0.2.0/24`,
   `198.51.100.0/24`, or `2001:db8::/32`.
4. Run `tests/run.sh` and any additional tests relevant to the changed
   components.
5. Submit a pull request describing behavior, validation, dependencies, and
   security or compatibility implications.

Shell must be suitable for its declared interpreter. Python should use the
standard library unless a packaged dependency is justified. Prefer Debian
package names and avoid download-and-execute installation instructions.

## Reports and fixtures

Sanitize diagnostics before sharing them. Synthetic fixtures are preferred;
captured traffic must have documented consent and contain no secrets or
personal data.

Contributions are accepted under the repository's MIT License. Do not submit
code, captures, fixtures, or text that you are not authorized to contribute.
