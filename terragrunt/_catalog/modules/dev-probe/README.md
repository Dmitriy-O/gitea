# Private dev probe

An optional disposable instance for SSM smoke tests. Supply the private subnet, application SG, dev profile, Ansible AMI and rendered runtime with auto-start disabled. `instance_id` identifies the tunnel target. Excluded from the ordinary environment queue. See [verification](../../../../docs/verification.md) for opt-in and cleanup.
