# Private project

The [root](../../main.tf) calls this module once per project. Supply a new name and a set of environment names. The caller configures the Microsoft Azure DevOps provider. Outputs are the project ID and sorted environment names. Project deletion is blocked while the lifecycle guard remains. Environments are created without deployment approvals. Configure checks and restrict pipeline permissions before connecting production resources.
