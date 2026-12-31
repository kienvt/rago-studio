//! Atomic disk persistence and domain-separated salted BLAKE3 vault passphrase
//! verification for `rago-daemon` (`.rago/studio/governance_state.json` & `policygate.toml`).

use std::fs;
use std::path::{Path, PathBuf};

use serde::Serialize;
use serde::de::DeserializeOwned;
use uuid::Uuid;

const PASSPHRASE_ROUNDS: usize = 4096;

/// Returns `<workspace_root>/.rago/studio`.
pub fn studio_data_dir(workspace_root: &Path) -> PathBuf {
    workspace_root.join(".rago").join("studio")
}

/// Atomically writes `bytes` to `path` via a sibling temporary file + rename so
/// crashes never leave half-written JSON or TOML files.
pub fn atomic_write_bytes(path: &Path, bytes: &[u8]) -> std::io::Result<()> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    let tmp_name = format!(
        ".{}.tmp.{}",
        path.file_name().and_then(|n| n.to_str()).unwrap_or("state"),
        Uuid::new_v4().simple()
    );
    let tmp_path = path.with_file_name(tmp_name);
    fs::write(&tmp_path, bytes)?;
    fs::rename(&tmp_path, path)?;
    Ok(())
}

pub fn save_json_atomic<T: Serialize>(path: &Path, value: &T) -> std::io::Result<()> {
    let bytes = serde_json::to_vec_pretty(value)
        .map_err(|e| std::io::Error::new(std::io::ErrorKind::InvalidData, e))?;
    atomic_write_bytes(path, &bytes)
}

pub fn load_json_if_exists<T: DeserializeOwned>(path: &Path) -> Option<T> {
    let bytes = fs::read(path).ok()?;
    serde_json::from_slice(&bytes).ok()
}

/// Stretched domain-separated salted BLAKE3 hash for local Vault passphrase verification.
/// Never stores plaintext passphrases on disk.
pub fn hash_passphrase_blake3(salt: &str, passphrase: &str) -> String {
    let mut current = blake3::derive_key(
        "rago-studio vault passphrase v1",
        format!("{salt}:{passphrase}").as_bytes(),
    );
    for _ in 0..PASSPHRASE_ROUNDS {
        let mut h = blake3::Hasher::new();
        h.update(&current);
        h.update(salt.as_bytes());
        current = *h.finalize().as_bytes();
    }
    hex::encode(current)
}

/// Constant-time comparison of salted BLAKE3 passphrase digest.
pub fn verify_passphrase_blake3(salt: &str, passphrase: &str, expected_hex: &str) -> bool {
    let actual = hash_passphrase_blake3(salt, passphrase);
    let a = actual.as_bytes();
    let b = expected_hex.as_bytes();
    if a.len() != b.len() {
        return false;
    }
    let mut diff: u8 = 0;
    for (x, y) in a.iter().zip(b.iter()) {
        diff |= x ^ y;
    }
    diff == 0
}
