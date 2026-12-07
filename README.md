# openssh-static

Statically linked [OpenSSH Portable](https://github.com/openssh/openssh-portable) client binaries for Linux, built automatically from upstream release tags.

Useful for systems that ship an old OpenSSH client and cannot be upgraded easily (e.g. NAS devices), so you can use newer features such as the post-quantum hybrid key exchange `mlkem768x25519-sha256` without touching system paths.

## What you get

Each release contains one archive per architecture:

- `openssh-static-<tag>-x86_64.tar.gz`
- `openssh-static-<tag>-aarch64.tar.gz`
- a matching `.sha256` file for each archive

Contents: `ssh`, `scp`, `sftp`, `ssh-keygen`, `ssh-keyscan`.

Only the client tools are built. There is no `sshd`.

Pick the archive that matches `uname -m` on the target machine: `x86_64` for Intel/AMD, `aarch64` for 64-bit ARM.

## How it works

A scheduled GitHub Actions workflow (daily, `04:17 UTC`):

1. Looks up the newest `V_x_y_Pz` tag of `openssh/openssh-portable`.
2. Checks whether this repository already has a release with that tag.
3. If not, builds both architectures with the [`Dockerfile`](Dockerfile) (Alpine, musl, `./configure --with-ldflags=-static`) on native x86_64 and arm64 runners.
4. The build fails unless the binary is statically linked and offers `mlkem768x25519-sha256` and `sntrup761x25519-sha512`.
5. Creates a release named after the upstream tag and attaches the archives and checksums.

The workflow can also be started manually (Actions > build-openssh-static > Run workflow) with a specific upstream tag.

The source is built unmodified from the upstream tag. The binaries are not signed.

## Usage

```sh
sha256sum -c openssh-static-<tag>-<arch>.tar.gz.sha256   # run next to the downloaded files
mkdir -p /some/own/directory
tar -xzf openssh-static-<tag>-<arch>.tar.gz -C /some/own/directory
/some/own/directory/ssh -V
/some/own/directory/ssh -Q kex | grep -E 'mlkem|sntrup'
```

To use it instead of the system `ssh`, put its directory first in `PATH` (for example in `~/.profile`):

```sh
export PATH=/some/own/directory:$PATH
```

Cron jobs and services do not read `~/.profile`. Set `PATH` in the cron line or call the binary by its full path.

Check which key exchange is negotiated with a server:

```sh
ssh -v user@host exit 2>&1 | grep 'kex: algorithm'
```

## Configuration

The binaries are built with the default prefix `/usr/local`. The client reads the system-wide configuration from `/usr/local/etc/ssh_config` if that file exists. Your per-user `~/.ssh/config`, keys and `known_hosts` work as usual.

## Build locally

```sh
docker build -t openssh-static .
docker create --name tmp openssh-static /ssh
for f in ssh scp sftp ssh-keygen ssh-keyscan; do docker cp tmp:/$f .; done
docker rm tmp
```

Use `--build-arg OPENSSH_TAG=V_10_2_P1` to select a specific upstream tag.

## License

OpenSSH is distributed under the BSD license, see the [upstream repository](https://github.com/openssh/openssh-portable/blob/master/LICENCE).
