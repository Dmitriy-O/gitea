# Regional VPC

A private /16 and two distinct us-east-1 zones define public, application and database subnets. Application route tables include the S3 gateway endpoint. NAT modes are disabled, single and per_az. Runtime AWS APIs require NAT in this design. Production sends VPC flow logs to CloudWatch with 30-day retention.

Consumers use the VPC ID, ordered subnet IDs, availability zones, route tables and endpoint identifiers. Apply this unit first and remove it last.
