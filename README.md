# DSD Stuff
This repository contains stuff for my DSD class. If you're not taking DSD, you'll probably have no idea what this is. That's fine. It's not meant for you.

# What's here
- **HDL modules**: every `.spade` file in `src` is an HDL module. They're also listed at the top of `src/main.spade`.
- **Harness**: the harness, written in Rust, is at `src/main.rs`. It runs all of the tests.
- **Build and CI nonsense**: `flake.*`, `swim.*`, `cargo.*`, `.github/**/*`, and `.envrc` are all related to build and continuous integration. I don't have the energy to explain them. Explore at your own risk.
- **VCD files**: although all of that build and CI nonsense means that everything here is highly reproducible, it is only reproducible on macOS and Linux. As such, I have included all of the test results as VCD files, so you don't have to run anything. Just use [surfer](https://gitlab.com/surfer-project/surfer) or [GTKWave](https://gtkwave.sourceforge.net) to view them.

# Additional notes
Please do not worry: I was only mildly harmed in the creation of this code.
