# PROD foundation only — manual dispatch
Manual GitHub prod approval, protected main only. Audit all workflows that can use prod
before attaching any writes. Keep release automation off. Never use root for CI.
Do not start until budget, deletion of flow logs, and independent recovery for
partial applies / stale NAT EIP associations are agreed. Existing backend permissions,
network-plan, network and security permissions plus the separate flow boundary are
required. Review the actual live policies (not just filenames). Do not attach bulk cleanup.
Use the cleanup policy only during approved teardown; remove it and all write permissions
afterwards. Review SG revoke and route modification privileges even in create policies.
No permission simulation, budget ceiling or automatic cleanup is provided.

1. With PROD_FOUNDATION_GATE unset run plan for network. Check the 30 resources.
2. Only after separate approval of charges and IAM, set the prod environment variable
   PROD_FOUNDATION_GATE=create-network. Dispatch create on main with the exact confirmation
   token from the preview; approve prod. Clear the variable immediately afterwards.
3. For security-groups repeat plan then create with create-security-groups. Requires real
   network state and a live VPC. Expected 5 groups + 11 rules. Review external 80/443
   ingress on ALB, outbound 443 from app, and all internal references before approval.
4. Each write re-plans and checks resource changes against the preview token before
   applying its own saved plan. This is not a signature. A changed SHA or plan requires
   fresh review. Keep other writers paused. Inspect AWS and state on any failure;
   partial inventories are intentionally blocked. A failed post-check does not roll back.
5. Removal only before any other PROD units exist. Verify there are no external users
   or unmanaged dependencies. Back up required logs first. Use plan-removal for
   security-groups, review IDs, then remove with remove-security-groups gate and token.
   Clear gate. Repeat for network using remove-network. Includes deleting the VPC flow
   log group, role, NATs and EIPs. Confirm AWS inventory and billing, not just state.
   Other state files/locks block network removal except empty security state. Never
   remove a state file to bypass the check. IAM authorization for disassociation with
   a remaining association may require separate operator intervention. No blanket grant.
