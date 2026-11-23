# Domain Documentation Configuration

## Layout
Single-context

## Structure

- `GLOSSARY.md` at repository root - Contains all domain terminology definitions
- `docs/adr/` directory at repository root - Contains Architecture Decision Records (ADRs)

## Consumer Rules

### GLOSSARY.md
- All domain-specific terminology must be defined in the root `GLOSSARY.md`
- Terms should be alphabetically ordered
- Each entry follows the format:
  ```
  ### Term Name
  Definition of the term. May include examples, context, and related terms.
  ```
- References to other terms should use backticks: `term`

### ADRs (docs/adr/)
- All architecture decisions must be documented in `docs/adr/`
- Each ADR follows the [ADR 0001](https://github.com/joelparkerhenderson/architecture-decision-record) format
- ADRs are named with date-prefix: `YYYY-MM-DD-<title>.md`
- ADRs must include:
  - Context
  - Decision
  - Consequences
- ADRs should be referenced in code comments where relevant

## Maintenance

- Update `GLOSSARY.md` when new domain terms are introduced
- Create a new ADR for any significant architectural change
- Review and update domain documentation during sprint planning

## Tooling

Agent skills will:
- Read `GLOSSARY.md` to understand domain terminology
- Read ADRs in `docs/adr/` to understand architectural constraints
- Use the domain model to improve code suggestions and analysis