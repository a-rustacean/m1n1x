# m1n1x installer kit

This kit installs experimental NixOS beside macOS. The `board` and `model` files identify the target. The launcher checks the Mac model against the kit before starting.

1. Make and test a full macOS backup. The installer resizes the internal disk.
2. Run macOS 26.6.2 or newer and connect AC power and reliable internet.
3. Read `GUIDE.md` on another device before restarting into Recovery.

From macOS Terminal, run:

```sh
bash preflight.command
bash Install.command --verify-only
bash Install.command
```

License notices are in `notices/`.
