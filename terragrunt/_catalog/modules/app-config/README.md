# Application configuration

Publishes SSM settings and separate database, application and metrics secrets. Write-only secret values stay out of Terraform state. The cache secret comes from the cache unit. Outputs expose paths and ARNs only.

A Python 3.12 Lambda runs in application subnets with the application SG. Only its role may read both database identities. It verifies the RDS hostname and CA, serializes initialization, checks existing role privileges and schema ownership, grants limited access, then tests DDL with a rollback. A mismatch fails the apply. The apply runner needs Python, pip, binary wheel downloads and access to the AWS RDS trust store. Run through the app-config environment unit after network, security groups, RDS, storage and cache.
