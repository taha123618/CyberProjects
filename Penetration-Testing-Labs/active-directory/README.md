# Active Directory Security Lab

## Objective

Build an isolated Active Directory range to study domain enumeration, identity weaknesses, Kerberos, delegation, ACL abuse, and privilege escalation.

## Architecture

Use a dedicated hypervisor with one domain controller, two member servers, and one analyst VM on an internal-only host-only network. Do not attach this range to a corporate domain or VPN.

```mermaid
flowchart LR
  A["Analyst VM<br/>(BloodHound CE / Impacket)"] -->|"Host-Only 192.168.56.0/24"| DC["dc01 (Windows Server)<br/>192.168.56.10 · lab.invalid"]
  A -->|"Host-Only 192.168.56.0/24"| WS["ws01 (Windows 10)<br/>192.168.56.20 · Domain Member"]
  WS <-->|"Kerberos / LDAP / SMB"| DC
```

## Prerequisites

- Hypervisor with host-only networking (VirtualBox + Vagrant)
- Windows Server evaluation images and Windows 10/11 evaluation VMs
- 16 GB+ RAM and 100 GB+ disk
- BloodHound Community Edition and Impacket, used only in the lab

## Configuration

- [scripts/analyze_ad_graph.py](scripts/analyze_ad_graph.py) + [samples/lab-ad-snapshot.json](samples/lab-ad-snapshot.json) — zero-VM BloodHound-style ACL, AS-REP Roasting, Kerberoasting, and Unconstrained Delegation analyzer (runs natively on macOS Apple Silicon / Linux / Windows).
- [Vagrantfile](Vagrantfile) — defines `dc01` (`192.168.56.10`) and `ws01` (`192.168.56.20`) on an isolated VirtualBox host-only subnet.
- [scripts/setup-domain.ps1](scripts/setup-domain.ps1) — promotes `dc01` to the synthetic `lab.invalid` Active Directory forest using `LAB_DOMAIN_ADMIN_PASSWORD`.
- [scripts/join-domain.ps1](scripts/join-domain.ps1) — points `ws01` DNS to `dc01` and joins `lab.invalid`.

## Zero-VM Option (macOS Apple Silicon / Low-RAM Hosts)

Run the offline Active Directory attack-path and Kerberos posture analyzer without provisioning Windows VMs:

```sh
cd Penetration-Testing-Labs/active-directory
python3 scripts/analyze_ad_graph.py samples/lab-ad-snapshot.json
python3 -m unittest discover -s scripts -p 'test_*.py' -v
```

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

## Troubleshooting

- **Vagrant stops with `Set LAB_DOMAIN_ADMIN_PASSWORD ...`**: the variable is read by the `Vagrantfile` on every invocation, so `vagrant reload`/`vagrant provision` need it exported again in the same shell.
- **`dc01` or `ws01` stays unreachable at `192.168.56.10`/`.20`**: confirm the host-only adapter exists outside the guest (`VBoxManage list hostonlyifs`) and that another lab range is not already using `192.168.56.0/24`.
- **Provisioning times out on cleanup/WinRM**: Windows evaluation boxes need time to boot. Run `vagrant reload dc01` once after the first `up`, then `vagrant up ws01`. On slow disks, raise the boot timeout in the `Vagrantfile`.
- **Box download fails or the guest has no internet**: the Windows box must be fetched from Vagrant Cloud before provisioning; pre-pull it with `vagrant box add gusztavvargadr/windows-server` on a connected host.
- **VirtualBox conflicts with Hyper-V/WSL2 on Windows**: disable Hyper-V for the session or use a hypervisor without the conflict; host-only networking must be functional for the range to be isolated.
- **Domain join fails on `ws01`**: the DC must finish promoting `lab.invalid` first, and both VMs must share the host-only network only. Re-run `vagrant provision ws01` after the DC reports the domain ready.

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

## References & Further Learning

- [BloodHound Documentation](https://bloodhound.readthedocs.io/)
- [Impacket](https://github.com/fortra/impacket)
- [NetExec](https://github.com/Pennyw0rth/NetExec)
- [Securing Active Directory Best Practices](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/best-practices-for-securing-active-directory)
