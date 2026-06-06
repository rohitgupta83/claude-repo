# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Salesforce DX (SFDX) project — an Enterprise HR Suite for talent acquisition and employee lifecycle management, built on Salesforce API version 66.0. The default target org is **Production org** (set in `.sf/config.json`).

## Common Commands

```bash
npm install                      # Install dependencies
npm run lint                     # ESLint across all JS/LWC/Aura
npm run prettier                 # Auto-format all code (Apex, JS, etc.)
npm run prettier:verify          # Check formatting without writing
npm run test:unit                # LWC Jest tests only
npm run test:unit:watch          # Watch mode for LWC tests
npm run test:unit:coverage       # Coverage report
```

Run a single component's tests:
```bash
npx jest force-app/main/default/lwc/<componentName>
```

Salesforce org operations (requires authenticated org):
```bash
sf project deploy start          # Deploy to org
sf project retrieve start        # Pull from org
sf org create scratch            # Create scratch org (config/project-scratch-def.json)
```

Deploy a specific object or directory:
```bash
sf project deploy start --source-dir force-app/main/default/objects/Candidate__c --target-org "Production org" --wait 15
```

## Architecture

```
force-app/main/default/
├── objects/          # Custom object + field metadata (XML)
├── tabs/             # Object tabs
├── lwc/              # Lightning Web Components (primary UI — not yet populated)
├── aura/             # Legacy Aura components (prefer LWC for new work)
├── classes/          # Apex backend classes
├── triggers/         # Apex triggers
├── layouts/          # Page layouts
├── flexipages/       # Lightning record/app pages
└── permissionsets/
```

### Data Model

The domain is a recruitment pipeline. Objects built so far:

| Object | API Name | Key Detail |
|---|---|---|
| Candidate | `Candidate__c` | Hub of the pipeline; created from Lead conversion or direct entry. Has `Email__c`, `Phone__c`. History tracking enabled. |
| Job Position | `Job_Position__c` | Headcount request per department. Auto-number name `JP-{0000}`. Has `Department__c` picklist (HR, Engineering, Sales, Finance, Operations, Legal). Intended to aggregate candidate pipeline via roll-up summaries on Application records. |

An **Application** object (linking Candidate to Job Position) is implied by the Job_Position__c description but not yet created.

### Key Architectural Points

- **LWC** is the primary UI framework. Each component lives in its own folder under `lwc/` with `.html`, `.js`, `.js-meta.xml`, and optionally `.css`/`.test.js`. LWC calls Apex via `@wire` or imperative `import` from `@salesforce/apex/ClassName.methodName`.
- **Aura components** exist for legacy reasons — prefer LWC for new development.
- **Metadata** (objects, layouts, flexipages, permissionsets) is stored as XML in the corresponding directories. Field metadata lives under `objects/<ObjectName__c>/fields/`.

## Custom Slash Commands

Project-level slash commands are in `.claude/commands/`:

- `/create-object <name> | <purpose> | <sharing model> | <features> | <parent object>` — generates a custom object + tab specification
- `/create-field <object> | <label> | <type> | <details> | <required>` — generates a custom field spec with Field-Level Security table
- `/create-Relationship <type> | <parent> | <child> | ...` — generates a relationship field spec (Lookup, Master-Detail, or Many-to-Many)

## Code Quality

Pre-commit hooks (Husky + lint-staged) automatically run on staged files:
- **Prettier** formats all staged code files (Apex, JS, XML, HTML, CSS, etc.)
- **ESLint** runs on Aura and LWC JavaScript
- **Jest** runs only tests related to staged LWC files (`--bail --findRelatedTests --passWithNoTests`)

ESLint config (`eslint.config.js`):
- Aura files: `@salesforce/eslint-plugin-aura` recommended + locker configs
- LWC files: `@salesforce/eslint-config-lwc/recommended`
- LWC test files: same as LWC but with `@lwc/lwc/no-unexpected-wire-adapter-usages` disabled

Do not disable these rule sets.

## Testing

LWC unit tests use Jest with `@salesforce/sfdx-lwc-jest`. Test files are co-located with components at `lwc/<component>/<component>.test.js`.

Scratch org definition for integration/manual testing: `config/project-scratch-def.json` (Developer edition, Lightning Experience enabled).
