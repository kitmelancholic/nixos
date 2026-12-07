# Spec Delta

## ADDED Requirements

### Requirement: firmware refreshes its metadata at most daily, and again after a failure
`dangonix firmware` SHALL run `fwupdmgr refresh --force` when `--refresh` is given or the stamp `$XDG_STATE_HOME/dangonix/firmware-refresh` is missing or older than 24 hours. It SHALL touch the stamp and report `refreshed` true only when the refresh exits 0 or 2 (metadata already current). After any other exit it SHALL leave the stamp as it was, warn `fwupdmgr refresh failed`, report `refreshFailed` true, and still list devices and updates with exit 0.

#### Scenario: Refresh fails
- **WHEN** the stamp is older than 24 hours and `fwupdmgr refresh` exits 1
- **THEN** the stamp keeps its old time, the output says `metadata refresh failed (retried next run)`, `data.refreshFailed` is true, and the next `dangonix firmware` tries the refresh again

#### Scenario: Metadata already current
- **WHEN** the stamp is missing and `fwupdmgr refresh` exits 2
- **THEN** the stamp is touched and `data.refreshed` is true
