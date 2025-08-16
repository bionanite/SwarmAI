# SwarmAI Improvement Task List

This document outlines the prioritized roadmap for evolving SwarmAI from a prototype into a production-grade, multi-tenant SaaS platform.

---

## Phase 1: Foundations (Target: 30 Days) ✅

**Outcome:** A durable, reliable, single-tenant system ready for internal testing.

- [x] **[L]** **Integrate Oban for Durable Execution**
    - [x] Replace the in-memory `DAGRunner` with Oban workers.
    - [x] Port the existing linear and DAG execution logic to `Oban.Worker` modules.
    - [x] **Acceptance Criteria:** A playbook run can be started, the application can be restarted, and the run will resume and complete successfully.

- [x] **[M]** **Implement Core Database Schema**
    - [x] Create Ecto migrations and schemas for `tenants`, `users`, `playbook_runs`, and `artifacts`.
    - [ ] Refactor the application to read/write run data from the database instead of in-memory.
    - [ ] **Acceptance Criteria:** A new playbook run creates records in the `playbook_runs` table, and the final result is persisted upon completion.

- [x] **[M]** **Implement OTP Supervision Strategy**
    - [x] Create a `SwarmAI.Runtime.Supervisor` and a `DynamicSupervisor` named `SwarmAI.Runtime.GeneSupervisor`.
    - [x] Refactor agent code to run genes within isolated, supervised processes via the `DynamicSupervisor`.
    - [ ] **Acceptance Criteria:** An integration test proves that a gene that crashes or times out is terminated without crashing its parent agent process.

- [x] **[S]** **Add Basic Observability**
    - [x] Integrate `telemetry_metrics` and expose a `/metrics` endpoint for Prometheus.
    - [ ] Add metrics for Oban job durations (`oban.job.stop.duration`) and Phoenix API latency (`phoenix.endpoint.stop.duration`).
    - [ ] **Acceptance Criteria:** During a test run, metrics for job and API performance are visible and can be scraped.

---

## Phase 2: Scale & Safety (Target: 30-60 Days)

**Outcome:** A secure, multi-tenant, and horizontally scalable platform.

- [ ] **[L]** **Implement Multi-Tenancy**
    - [ ] Add a `tenant_id` to all relevant database tables and enforce it with foreign key constraints.
    - [ ] Implement a `Repo` wrapper or use a library to automatically scope all database queries to the current tenant.
    - [ ] Integrate an external identity provider (e.g., Auth0) for user authentication.
    - [ ] **Acceptance Criteria:** Integration tests confirm that API calls made by a user in Tenant A can neither read nor write data belonging to Tenant B.

- [ ] **[M]** **Externalize Secrets Management**
    - [ ] Integrate a secrets management tool like HashiCorp Vault or use the cloud provider's native solution (e.g., AWS Secrets Manager).
    - [ ] Remove all secrets (API keys, database URLs, etc.) from configuration files and environment variables.
    - [ ] **Acceptance Criteria:** The application successfully starts and connects to external services using secrets fetched at runtime. The CI pipeline fails if any hardcoded secrets are detected.

- [ ] **[M]** **Centralize Artifact Storage**
    - [ ] Refactor all genes that write to the local `out/` directory.
    - [ ] Implement logic to stream generated files to an S3-compatible object store.
    - [ ] All storage paths must be prefixed with the `tenant_id` (e.g., `s3://bucket/{tenant_id}/{run_id}/...`).
    - [ ] **Acceptance Criteria:** An end-to-end test verifies that a generated artifact is correctly uploaded to the object store under the correct tenant-specific path.

- [ ] **[L]** **Enable Horizontal Scaling**
    - [ ] Configure `libcluster` to allow multiple Elixir nodes to form a cluster in the target deployment environment (e.g., Kubernetes).
    - [ ] Enable Oban's distributed plugins to ensure jobs are balanced across all nodes.
    - [ ] **Acceptance Criteria:** A load test demonstrates that when a new application node is added to the cluster, it begins processing jobs from the queue, reducing the overall load.

---

## Phase 3: SaaS & Marketplace (Target: 60-90 Days)

**Outcome:** A feature-complete product ready for a public launch.

- [ ] **[M]** **Build Policy & Budget Engine**
    - [ ] Implement the `costs` database table.
    - [ ] Create a `GenServer` or use a time-series database to track real-time spending per tenant.
    - [ ] Enforce budget caps by checking against the tenant's budget before executing costly operations (like LLM calls).
    - [ ] **Acceptance Criteria:** An integration test shows that a playbook run is automatically halted with an error message when its tenant's budget is exceeded.

- [ ] **[L]** **Implement DNA Signing & Verification**
    - [ ] Develop a command-line tool or mix task for developers to cryptographically sign a "DNA pack" (a collection of genes/agents).
    - [ ] Implement a verification step in the runtime that checks the signature of a DNA pack before it can be loaded or executed by a tenant.
    - [ ] **Acceptance Criteria:** The system refuses to run a gene from a DNA pack that has been tampered with after signing.

- [ ] **[M]** **Productize the Public API**
    - [ ] Design and implement a clean, versioned public API (GraphQL is recommended).
    - [ ] Add essential API features like rate limiting, API key management for users, and comprehensive documentation.
    - [ ] **Acceptance Criteria:** A suite of API tests covers all public endpoints, including authentication, authorization, and rate-limiting behaviors.

- [ ] **[L]** **Develop Marketplace MVP**
    - [ ] Create the UI and backend systems for developers to upload their signed DNA packs.
    - [ ] Build a browser for users to discover, review, and "install" public DNA packs into their tenant's environment.
    - [ ] **Acceptance Criteria:** A user can successfully browse the marketplace, add a new agent from a public developer, and run it within their own tenant.
