# Publication Review Checklist

Use this checklist before making the repository public.

## Repository content

- [ ] No generated private keys.
- [ ] No issued VPN profiles.
- [ ] No `.pem`, `.key`, `.ovpn`, `.p12`, or license files.
- [ ] No active public IP addresses or production hostnames.
- [ ] No institution-specific account names.
- [ ] No deployment-specific usernames.
- [ ] No internal license server files or host IDs.
- [ ] No active cloud account identifiers.

## Documentation

- [ ] All values are placeholders or neutral examples.
- [ ] Scripts clearly state that variables must be reviewed first.
- [ ] Config files clearly state that they are starting points.
- [ ] README explains the scope and safety notes.
- [ ] Remote-access documents point to scripts using current filenames.

## Git check

```bash
grep -RniE 'private key|BEGIN .*PRIVATE|password|secret|license.dat|hostid|\.pem|\.key|\.ovpn|public-ipv4' .
find . -type f | sort
```
