# Contributing

1. Read [ARCHITECTURE.md](ARCHITECTURE.md) and [BLOOD_IMPLEMENTATION.md](BLOOD_IMPLEMENTATION.md).
2. Keep the engine pure: analysis takes `[u8]` and returns findings. Only `cli/` may touch
   the file system.
3. Every new answer is a `Finding` with a certainty. Never report a hypothesis as observed,
   and never add a tool that has no implementation — register it and let it answer
   `Unsupported`.
4. Bounds-check every read of untrusted bytes.
5. Add a test with a synthetic fixture for every new module.
6. Run before opening a change:

   ```sh
   blood check .
   blood test --engine vm .
   ```

7. Keep the docs true: if a capability changes, change the table in `README.md` too.
