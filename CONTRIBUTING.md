# Contributing to Vault Archivist

Thank you for your interest in Vault Archivist! This document describes how to get involved.

**Languages: 🇬🇧 English | [🇯🇵 日本語](CONTRIBUTING.ja.md)**

---

## Ways to Contribute

| What you have | Where to go |
|---|---|
| 🐛 **A bug** to report | [Open an Issue](https://github.com/vault-archivist/vault-archivist/issues/new?template=bug-report.yml) with the Bug Report template |
| ✨ **A feature idea** | [Open an Issue](https://github.com/vault-archivist/vault-archivist/issues/new?template=feature-request.yml) with the Feature Request template, **or** start a thread in [Discussions › Ideas](https://github.com/vault-archivist/vault-archivist/discussions/categories/ideas) |
| ❓ **A question** about setup, usage, troubleshooting | [Discussions › Q&A](https://github.com/vault-archivist/vault-archivist/discussions/categories/q-a) |
| 🎉 **Share your use case** or workflow | [Discussions › Show & Tell](https://github.com/vault-archivist/vault-archivist/discussions/categories/show-and-tell) |
| 💼 **Commercial use / organizational deployment** | [Commercial Inquiry Issue](https://github.com/vault-archivist/vault-archivist/issues/new?template=commercial-inquiry.yml) **or** email <hello.vault.archivist@gmail.com> |
| 🛡️ **A security issue** | Email <hello.vault.archivist@gmail.com> directly — do **not** open a public Issue |

## Before You File

1. **Search [existing Issues](https://github.com/vault-archivist/vault-archivist/issues?q=is%3Aissue) and [Discussions](https://github.com/vault-archivist/vault-archivist/discussions)** to avoid duplicates.
2. **Check the [troubleshooting guide](https://github.com/vault-archivist/vault-archivist/blob/main/_onboarding/troubleshooting.md)** for common setup / sync / authentication issues.
3. **Read the [quickstart guide](https://github.com/vault-archivist/vault-archivist/blob/main/_onboarding/quickstart.md)** if you're new.

## Pull Requests

We welcome pull requests for:

- **Documentation improvements** (typos, clarifications, translations)
- **Bug fixes** with a clear reproduction
- **Small enhancements** that align with the project's [architecture](https://github.com/vault-archivist/vault-archivist/blob/main/_docs/architecture.md)

For **larger changes** (new modules, breaking changes, architectural shifts), please **open a Discussion first** so we can align on the approach before you invest the work.

### PR Checklist

- [ ] Branch from `main`, name it descriptively (e.g., `fix/ingest-quarantine-edge-case`, `docs/typo-quickstart`)
- [ ] Make focused commits with clear messages
- [ ] Update relevant documentation in `_onboarding/` if behavior changes
- [ ] Verify your changes don't trigger the personal-info scanner in `_product/scripts/build-distribution.sh`
- [ ] Reference the related Issue or Discussion in the PR description

### License Implications of Contributions

By submitting a pull request, you agree that your contribution will be licensed under the same [PolyForm Noncommercial 1.0.0](LICENSE.md) license as the rest of the project. You retain copyright to your contribution; you grant the project a perpetual, royalty-free license to use it.

If you need different terms for your contribution, please discuss with us before submitting.

## Code & Documentation Style

- **Shell scripts**: prefer `bash` over `zsh` for portability across Mac/Linux. Run `shellcheck` locally if possible.
- **PowerShell**: target PowerShell 5.1+ (Windows 10/11 default). Use `Join-Path $env:USERPROFILE` for user paths — never hard-code `C:\Users\<name>\`.
- **Markdown**: prefer concise, scannable structure (headings, tables, bullet lists) over prose.
- **Bilingual docs**: keep `*.md` (English) and `*.ja.md` (Japanese) in structural sync — same headings, same examples, but tailored phrasing.

## Code of Conduct

Be respectful, patient, and inclusive. This project welcomes contributors of all backgrounds and experience levels. Harassment, discrimination, or hostile behavior will not be tolerated. If you witness or experience unacceptable behavior, please contact <hello.vault.archivist@gmail.com>.

## Recognition

All non-trivial contributors are listed in the project's release notes and acknowledged in `README.md`. Thank you for helping make Vault Archivist better.

---

**Questions about contributing?** Open a thread in [Discussions › Q&A](https://github.com/vault-archivist/vault-archivist/discussions/categories/q-a) or email <hello.vault.archivist@gmail.com>.
