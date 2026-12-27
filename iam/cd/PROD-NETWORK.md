# First network only — 047472448571, us-east-1
Requires existing S3 backend, gitea-apply-prod role, prod environment with a reviewer and only protected main allowed.
Audit every workflow able to request environment prod. Leave automatic releases OFF.
Do not attach any of these policies to a user. Review IAM in Access Analyzer.
Create gitea-prod-network-plan at / and attach only to gitea-apply-prod after review.
Dispatch prod-network.yml from main. Review the 30 resources including two NATs and EIPs.
No apply step. No create grants. Do not deploy before approving budget and cleanup.
The flow boundary is a draft for the future flow role, NOT a permission to attach to the deployment role.
Use the existing identity attachment map as an alternative to manual attachments, not both.
Do not replace an existing attachment map or attach the boundary as a permission.
Not a full production deployment. No DNS, compute, database, or DEV changes.
