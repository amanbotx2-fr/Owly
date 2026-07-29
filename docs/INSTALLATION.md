# Installing Owly

Owly 1.0.0 supports macOS 13 or newer on Apple Silicon and 64-bit Intel Macs.

## Homebrew

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew install owly
owly --version
```

Homebrew 6 requires the one-time trust command for third-party taps. Formula-level trust is
intentionally narrower than trusting the entire tap.

The formula installs the universal release and its required SwiftPM resource bundle together. No
Swift toolchain is required for this installation path.

Upgrade:

```bash
brew update
brew upgrade owly
```

Uninstall:

```bash
brew uninstall owly
brew untap amanbotx2-fr/owly
```

## Release archives

Choose one archive from the [v1.0.0 release](https://github.com/amanbotx2-fr/Owly/releases/tag/v1.0.0):

| Archive | Architecture |
| --- | --- |
| `owly-1.0.0-universal-apple-darwin.tar.gz` | Apple Silicon and Intel |
| `owly-1.0.0-arm64-apple-darwin.tar.gz` | Apple Silicon |
| `owly-1.0.0-x86_64-apple-darwin.tar.gz` | Intel |
| `owly-1.0.0-source.tar.gz` | Portable source package |

Verify the download before extracting:

```bash
curl -LO https://github.com/amanbotx2-fr/Owly/releases/download/v1.0.0/SHA256SUMS
grep 'universal-apple-darwin' SHA256SUMS | shasum -a 256 -c -
```

The command above verifies the universal archive. Replace the grep expression with the exact
archive name when downloading an architecture-specific or source archive.

Each binary archive contains:

- `owly`
- `Owly_StorageCore.bundle`
- `install.sh`
- `README.md`
- `LICENSE`

Keep the executable and resource bundle together when running from the extracted directory.
Install both safely with:

```bash
sudo ./install.sh
owly --version
```

The script uses `/usr/local` by default. Select another prefix with:

```bash
sudo PREFIX=/opt/local ./install.sh
```

To remove a script installation:

```bash
sudo rm /usr/local/bin/owly
sudo rm -rf /usr/local/libexec/owly
```

Review both explicit paths before running removal commands.

## Build from source

Source builds require Swift 6:

```bash
git clone --branch v1.0.0 https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift package resolve
swift build -c release
.build/release/owly --version
```

Run the complete validation suite:

```bash
swift test
swift format lint --recursive --strict Sources Tests Package.swift
swiftlint lint --strict
```

## Verify an installed command

```bash
owly --version
owly --help
owly scan --help
```

Homebrew is recommended because it keeps the executable and its resources correctly installed and
supports normal upgrades.
