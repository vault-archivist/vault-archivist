# Vault Archivist — Troubleshooting

> **Languages: 🇬🇧 English | [🇯🇵 日本語](troubleshooting.ja.md)**

Common issues and how to resolve them. If your issue isn't here, please open a [GitHub Issue](https://github.com/vault-archivist/vault-archivist/issues) or post in [Discussions](https://github.com/vault-archivist/vault-archivist/discussions).

---

## Setup issues

### `_onboarding/setup-mac.command` shows "permission denied" or "developer cannot be verified"

**Cause**: macOS Gatekeeper blocks unsigned executables.
**Fix**: Right-click the file → **Open** → confirm in the dialog. This is required only once.

### Claude CLI: `command not found`

**Cause**: PATH not refreshed after installation.
**Fix**:
- Close and reopen Terminal
- macOS: `source ~/.zshrc` or `source ~/.bash_profile`
- Windows: Reboot or sign out / in

### `brew install` fails

**Cause**: Homebrew not installed or outdated.
**Fix**:
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew update
```

### npm install fails on Windows

**Cause**: Node.js not installed or PATH issue.
**Fix**:
- Install Node.js LTS from <https://nodejs.org/>
- Reopen PowerShell after install
- Re-run `npm install -g @anthropic-ai/claude-code`

---

## Ingest issues

### Ingest does nothing when I click 1-ingest

**Check**:
1. Are there files in `~/Obsidian-Inbox/`? (or `%USERPROFILE%\Obsidian-Inbox\` on Windows)
2. Does the terminal pop up at all? If not, check executable permissions:
   ```bash
   chmod +x ~/Vault-Archivist/actions/*.command
   ```
3. Is Claude CLI authenticated? Run `claude --version` and `claude /login` to confirm.
4. Check for errors in the terminal output.

### Ingest shows "Claude CLI failed" or rate limit

**Cause**: API quota exceeded or transient network issue.
**Fix**:
- Wait 5-10 minutes and retry
- Check Claude usage: <https://claude.ai/settings/usage>
- Upgrade to Claude Max if you ingest large batches frequently

### Files end up in `wiki/_unsorted/` not `wiki/atomic/`

**Cause**: Confidence score below 0.5 (auto-classification uncertain).
**Fix**: This is expected behavior. Review `wiki/_unsorted/` periodically and manually move files to the right category, or improve frontmatter keywords for better future classification.

### Files end up in `raw/.quarantine/`

**Cause**: Confidential information detected (email, phone, credit card, etc.)
**Fix**: This is a safety feature. Review `raw/.quarantine/`:
- If safe, manually move to `raw/inbox/` and re-run ingest
- If truly sensitive, keep in quarantine or delete
- Customize the detection rules in `_instance/policies-override/機密情報ポリシー.md`

---

## Multi-device sync issues

### Files don't sync between Mac and Windows

**Check**:
1. Remotely Save is installed and enabled on **both** devices
2. Both are connected to the **same** cloud service (e.g., same OneDrive account)
3. Manual sync executed (cloud icon in left ribbon)
4. `.obsidian/plugins/remotely-save/data.json` is in **ignore list** (otherwise auth tokens overwrite each other)

### Sync Direction keeps resetting to Bidirectional after Obsidian restart

**Cause**: `data.json` of Remotely Save itself is being synced, overwriting your settings.
**Fix**: Add to Remotely Save's "Regex Of Paths To Ignore":
```
\.obsidian/plugins/remotely-save/data\.json
```

### `_instance/master.json` keeps getting overwritten

**Cause**: Two devices claiming Master simultaneously.
**Fix**:
- Decide which device is Master (typically the one you write from most)
- Run `_onboarding/switch-to-sub.command` on the other device
- Set Sub device's Remotely Save Sync Direction to `Increment-pull only`

### "actions/ folder is full of files I didn't put there"

**Cause**: Wrong-OS launchers are being synced from another device.
**Fix**: Add to Remotely Save's "Regex Of Paths To Ignore":
```
^actions($|/)
```
Then run `_onboarding/switch-to-master.command` (or `_onboarding/switch-to-sub.command`) again to repopulate with the correct OS launchers.

---

## Obsidian display issues

### `actions/operations-menu.ja.md` is the only thing visible in actions/

**Cause**: Obsidian's File Explorer hides `.command` and `.bat` files by default.
**Fix**: This is normal and intentional. Click execute links in the menu to launch batches. To see all files, enable Settings → Files & Links → "Detect all file extensions".

### `.command` files won't run from Obsidian (Gatekeeper warning)

**Cause**: macOS Gatekeeper blocking unsigned shell scripts.
**Fix**:
1. Finder → navigate to `actions/`
2. Right-click the `.command` file → **Open** → confirm dialog
3. Subsequent runs work normally (only the first time needs this)

### Plugin Enable / Disable doesn't persist after sync

**Cause**: `community-plugins.json` is being synced and overwritten.
**Fix**: Add to ignore list:
```
\.obsidian/community-plugins\.json
```
Then manually enable plugins on each device.

---

## Update issues

### After updating, my customizations are gone

**Cause**: You may have edited `_product/` directly (which gets overwritten on update).
**Fix**:
- Move your customizations to `_instance/policies-override/` (for policies) or `_instance/modules/{module}/overrides/` (for module behavior)
- See [Master operation policy](../_product/policies/マスター運用ポリシー.md) § 6 Customization paths

### `_instance/` shows version mismatch errors

**Cause**: Your `_instance/` was created with an older version, schema changed.
**Fix**:
- Check release notes for the new version's migration steps
- For breaking changes (MAJOR version bump), follow the upgrade guide
- Backup `_instance/` before updating MAJOR versions

---

## Performance issues

### Obsidian becomes slow with many notes

**Cause**: Large vault size (especially many images or `raw/archive/`).
**Fix**:
- Exclude `raw/archive/` from Obsidian search: Settings → Files & Links → Excluded files
- Disable graph view for large vaults
- Consider archiving old `output/{YYYY-MM}/` folders to external storage

### `1-ingest` takes a very long time

**Cause**: Many files in `raw/inbox/` or large files.
**Fix**:
- Process in batches (move some to a temporary folder first)
- Skip image OCR if not needed: edit `_instance/modules/ingest/overrides/...`
- Check Claude API response time at <https://status.anthropic.com/>

---

## License / commercial use

### Can I use Vault Archivist at my company?

**Short answer**: Probably not without a separate license, depending on use.

**Details**:
- **Free for noncommercial use** (personal, education, research, nonprofits)
- **Commercial use** (paid product, SaaS, internal company tool at for-profit company) requires a separate license
- **Contact**: <hello.vault.archivist@gmail.com> for commercial terms

### Can I modify Vault Archivist and redistribute?

**Yes**, under PolyForm Noncommercial 1.0.0:
- Modifications must remain noncommercial
- Must retain copyright notice
- Must include the license

For commercial redistribution, contact us first.

---

## When all else fails

1. **Check the FAQ on GitHub Discussions**: <https://github.com/vault-archivist/vault-archivist/discussions>
2. **Search existing Issues**: <https://github.com/vault-archivist/vault-archivist/issues?q=is%3Aissue>
3. **Open a new Issue**: Include:
   - OS and version
   - Vault Archivist version
   - Steps to reproduce
   - Expected vs. actual behavior
   - Terminal output / screenshots
4. **Email for sensitive issues**: <hello.vault.archivist@gmail.com>

---

**Most issues are configuration. Keep at it — it's worth the setup.**
