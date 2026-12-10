# Active Directory Security Lab

## Objective
Build an isolated Active Directory range to study domain enumeration, identity weaknesses, Kerberos, delegation, ACL abuse, and privilege escalation.

## Architecture
Use a dedicated hypervisor with one domain controller, two member servers, and one analyst VM on an internal-only network. Do not attach this range to a corporate domain or VPN.

## Prerequisites
- Hypervisor with host-only networking
- Windows Server evaluation images and Windows 10/11 evaluation VMs
- 16 GB+ RAM and 100 GB+ disk
- BloodHound Community Edition and Impacket, used only in the lab

## Exercises
1. Enumerate users, groups, computers, trusts, GPOs, and delegation relationships.
2. Use the BloodHound Community Edition graph to identify an authorized test path.
3. Validate one Kerberos weakness with a disposable lab account.
4. Demonstrate a local or domain permission boundary with synthetic data.
5. Rotate credentials and restore the range.

## Expected Results
An attack-path graph, scope-confirmed finding evidence, and remediation mapped to the domain control that failed.

## Remediation
Remove unnecessary domain privileges, enforce tiered administration, disable legacy protocols, rotate exposed credentials, protect privileged groups, and apply ACL and delegation reviews.

## Cleanup
Snapshot before exercises and revert domain-controller and member-server VMs after testing.

## Reproducible VM Range

The included `Vagrantfile` creates two host-only VirtualBox VMs:

- `dc01`: Windows Server at `192.168.56.10`
- `ws01`: Windows 10 at `192.168.56.20`

The VM boxes require a license-compatible Windows Vagrant setup. Run only on an isolated host-only network.

```sh
export LAB_DOMAIN_ADMIN_PASSWORD='choose-a-unique-lab-only-password'
vagrant up dc01
vagrant reload dc01
vagrant up ws01
```

Provisioning requires the same environment variable for each `vagrant` invocation, creates a synthetic `lab.invalid` domain, and joins `ws01`. Use a unique password; do not put real credentials in the Vagrantfile or shell history. Do not use this range on a corporate or production network.
