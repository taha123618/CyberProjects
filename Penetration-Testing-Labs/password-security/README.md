# Password Security Lab

## Objective
Study password hashing, weak credential policies, offline auditing, and password storage weaknesses using synthetic accounts and purpose-built hashes.

## Prerequisites
- Docker or a local Linux workstation
- John the Ripper and Hashcat from maintained packages
- Synthetic hash corpus and disposable test accounts

## Deployment

```sh
bash ../scripts/manage-lab.sh up password-security
bash ../scripts/manage-lab.sh exercise password-security
```

The service has no host port and is attached only to an internal network. It is used for synthetic hash auditing and stores no real credentials.
The fixture is a single synthetic raw-MD5 hash for `password`; the same raw hash format works with John the Ripper (`Raw-MD5`) and Hashcat (`-m 0`). Hashcat uses the CPU OpenCL implementation in the container.

## Workflow
```sh
# Never substitute real credential data
john --format=Raw-MD5 --wordlist=wordlist.txt lab-hashes.txt
hashcat -m 0 -a 0 lab-hashes.txt wordlist.txt
```

## Exercises
1. Compare unsalted MD5/SHA and modern salted password hashes.
2. Measure the impact of weak, reused, and predictable lab passwords.
3. Audit policy and account lockout behavior with authorized test users.
4. Verify MFA is required for privileged accounts.
5. Demonstrate remediation with Argon2id/bcrypt/scrypt and unique salts.

## Expected Results
A credential-strength matrix, storage finding, and password-policy remediation plan.

## Security and Cleanup
Never use real credentials or password dumps. Delete synthetic hashes and wordlist outputs after the exercise.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up password-security
bash ../scripts/manage-lab.sh exercise password-security
bash ../scripts/manage-lab.sh down password-security
```
