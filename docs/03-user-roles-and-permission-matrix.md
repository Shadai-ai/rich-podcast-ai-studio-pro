# 03. User Roles and Permission Matrix

| Action | Owner | Admin | Producer | Editor | Reviewer | Analyst | Billing |
|---|---|---|---|---|---|---|---|
| Read tenant projects | Yes | Yes | Yes | Yes | Yes | Yes | Yes |
| Create/edit drafts and assets | Yes | Yes | Yes | Yes | No | No | No |
| Approve current revision | Yes | Yes | No | No | Yes | No | No |
| Publish/unpublish | Yes | Yes | No | No | No | No | No |
| Manage team | Yes | Yes | No | No | No | No | No |
| Billing | Yes | No | No | No | No | No | Yes |
| Transfer ownership/delete tenant | Owner only | No | No | No | No | No | No |

Core implements read/write/approve/publish decisions. Team/billing/ownership endpoints remain backlog. All read roles can currently export editorial metadata; production introduces export:write and project-level ACLs. Reviewer can approve without editing; owner can self-approve in MVP. Business plan can require separation of duties. Guest contributor role is future and restricted to invited uploads/consent, never tenant-wide reading. Support operators have no default tenant access; use time-bound, approved, audited impersonation. Tenant comes from active organization selection plus server membership lookup, never from unverified model input.
