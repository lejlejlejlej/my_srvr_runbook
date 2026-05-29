# Linux Server Management Guide

This guide summarizes common Linux administration commands used in shared research and engineering workstations. It focuses on file management, user accounts, groups, permissions, shell setup, networking checks, and simple automation.

All names and paths are examples. Replace them with local values before use.

## 1. File and directory management

### Move or rename files and directories

```bash
mv source.txt destination.txt
mv project_folder/ /data/projects/project_folder/
```

Use this when moving configuration files, renaming template folders, or reorganizing project directories.

### Copy directories recursively

```bash
cp -R _template/ user01/
```

Use this to duplicate a base project directory for a new user or class exercise.

### Delete files or folders

```bash
rm -rf old_workspace/
```

Use with care. The `-r` flag removes directories recursively and `-f` skips confirmation.

### Archive and extract folders

```bash
# create archives
tar -cvf archive.tar project_folder/
tar -czvf archive.tar.gz project_folder/

# extract archives
tar -xvf archive.tar
tar -xzvf archive.tar.gz
```

Use this to package project submissions, move large folders, or preserve a snapshot before changing files.

### Create symbolic links

```bash
ln -s /data/shared/pdk user01/pdk
```

Symbolic links point to another path and can span filesystems. Confirm that the target path has the correct permissions.

### Inspect permissions

```bash
ls -l
```

Example output:

```text
drwxr-xr-x 2 user01 research 4096 Sep 29 12:00 project_folder
```

Meaning:

- `d` means directory.
- The first `rwx` group applies to the owner.
- The second group applies to the owning group.
- The third group applies to everyone else.

### Find files and search contents

```bash
find . -name "*.spice"
find /data -type f -name "*.lib"
grep -r "PDK_ROOT" ./scripts
```

Use this to locate rule files, technology files, libraries, or environment variable references.

### Navigation basics

```bash
pwd
cd project_folder
cd ..
ls
ls -la
```

Use `ls -la` when checking hidden files such as `.bashrc`, `.config`, and `.vnc`.

## 2. User and group management

### Create users

```bash
sudo adduser user01
sudo useradd -m -s /bin/bash user02
sudo passwd user01
```

`adduser` is usually more interactive. `useradd` is lower-level and should include `-m` to create the home directory and `-s` to set the login shell.

### Create groups

```bash
sudo groupadd research
sudo groupadd -g 2000 students
```

Use groups to control access to shared tools, datasets, project folders, and lab exercises.

### Add users to groups

```bash
sudo usermod -aG research user01
sudo usermod -aG research,students user02
```

Keep `-a` when using `-G`. Without `-a`, the command replaces the user's supplementary groups.

### Check group membership

```bash
groups user01
groups
id user01
```

Use these commands when a user cannot access a shared directory or tool path.

### List group definitions

```bash
getent group
getent group research
less /etc/group
```

The `/etc/group` format is:

```text
group_name:x:GID:user1,user2,user3
```

### Lock, unlock, or remove accounts

```bash
sudo passwd -l user01
sudo passwd -u user01
sudo deluser user01
sudo deluser --remove-home user01
sudo userdel -r user01
```

Use account removal only after confirming whether files must be archived.

## 3. Permissions and ownership

### Change owner and group

```bash
sudo chown user01:research project_folder/
sudo chown -R user01:students workspace/
```

Use `-R` only when you intend to update every nested file and folder.

### Change permissions

```bash
sudo chmod 770 project_folder/
sudo chmod -R 755 public_files/
```

Common modes:

- `770`: owner and group have full access; others have no access.
- `755`: everyone can read and execute; only owner can write.
- `700`: only owner can access.
- `600`: only owner can read/write.

### Set default permission behavior

```bash
umask
umask 002
```

Common values:

- `022`: new directories usually become `755`; new files usually become `644`.
- `002`: new directories usually become `775`; new files usually become `664`.

Use `002` for group-writable collaborative workspaces.

### Use access control lists

```bash
sudo setfacl -m u:user02:rwx project_folder/
getfacl project_folder/
```

Use ACLs when a specific user needs access without changing the whole group model.

### Check symbolic link behavior

```bash
ln -s /data/shared/pdk pdk_link
ls -l pdk_link
```

The permissions that matter are usually on the target path, not the link itself.

## 4. Environment and execution

### Temporary environment variables

```bash
export PATH="$PATH:/opt/tools/bin"
echo "$PATH"
```

This affects only the current shell session.

### Persistent shell setup

```bash
nano ~/.bashrc
source ~/.bashrc
```

Use this for persistent variables such as `PDK_ROOT`, `TOOL_ROOT`, `LD_LIBRARY_PATH`, or project shortcuts.

### Aliases

```bash
alias run_sim="ngspice top.spice"
```

Place aliases in `.bashrc` if they should persist.

### Execute scripts

```bash
chmod +x setup.sh
./setup.sh
bash setup.sh
sudo ./install.sh
```

Prefer reading a script before running it with `sudo`.

## 5. Basic networking

### Show network interfaces

```bash
ip a
ip route
```

Use this to confirm local IP addresses, default routes, and VPN interfaces.

### Secure file transfer

```bash
sftp user@host
get results.tar.gz
mget *.gds
```

Use `sftp` for simple manual file transfer.

### Remote login and switching user

```bash
ssh user@remote_host
sudo su - student01
```

Use `su -` to load the target user's login environment.

### VPN startup

```bash
sudo wg-quick up labvpn
sudo wg-quick down labvpn
```

Keep generated VPN profiles outside the repository.

### SSH port forwarding for GUI access

```bash
ssh -L 5901:localhost:5901 user@remote_host
vncviewer localhost:5901
```

Use this when a graphical service is bound to localhost on the remote server.

## 6. Workspace automation

### Example workspace deployment

```bash
#!/usr/bin/env bash
set -euo pipefail

while read -r username; do
    cp -R _template "$username"
    chown -R "$username:students" "$username"
    echo "Created workspace for $username"
done < users.list
```

Test with one account before running the script against a full user list.

## 7. Troubleshooting checklist

### Permission denied

```bash
ls -l path
groups user01
id user01
getfacl path
```

Check owner, group, mode bits, and ACLs.

### Symbolic link fails

```bash
ls -l link_name
namei -l link_name
```

Check every parent directory in the link path.

### Script does not run

```bash
ls -l script.sh
chmod +x script.sh
bash -n script.sh
```

`bash -n` checks syntax without executing the script.
