# Patches

We build upstream as is, plus the patches listed in `series`.

A patch is added only when upstream has the problem and has not fixed it, or when our app needs something
that does not belong upstream. Each patch file starts with:

- a link to the upstream pull request or issue, or a note that it is only ours;
- why we need it;
- the test that fails without it;
- when it can be removed.

Rules:

- A patch must not change what is visible on the wire. A client or a server that differs from every
  other Xray stands out.
- On every upstream release, try to drop each patch first, then rebase what is left.
- `scripts/prepare.sh` stops if a patch does not apply. Do not make it skip one.
