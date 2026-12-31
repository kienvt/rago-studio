//! Pure-Rust Unified Diff generator used to preview `fs/write_text_file` changes
//! in Desktop (`06-diff-file-review`), HITL Modal (`13`), and Mobile Approvals (`21`).

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DiffStats {
    pub added_lines: usize,
    pub removed_lines: usize,
    pub total_hunks: usize,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UnifiedDiffPreview {
    pub path: String,
    pub is_new_file: bool,
    pub unified_diff: String,
    pub stats: DiffStats,
}

/// Computes a clean unified diff with context lines using an LCS line diff table.
pub fn compute_unified_diff(
    path: &str,
    old_text: Option<&str>,
    new_text: &str,
    context_lines: usize,
) -> UnifiedDiffPreview {
    let is_new_file = old_text.is_none();
    let old_lines: Vec<&str> = old_text.map(|s| s.lines().collect()).unwrap_or_default();
    let new_lines: Vec<&str> = new_text.lines().collect();

    // Guard against quadratic memory blowup on massive files by falling back to whole-file hunk.
    let ops = if old_lines.len().saturating_mul(new_lines.len()) > 250_000 {
        let mut fallback = Vec::with_capacity(old_lines.len() + new_lines.len());
        for line in &old_lines {
            fallback.push(DiffOp::Remove(line));
        }
        for line in &new_lines {
            fallback.push(DiffOp::Add(line));
        }
        fallback
    } else {
        lcs_diff(&old_lines, &new_lines)
    };

    let mut added_lines = 0usize;
    let mut removed_lines = 0usize;
    for op in &ops {
        match op {
            DiffOp::Add(_) => added_lines += 1,
            DiffOp::Remove(_) => removed_lines += 1,
            DiffOp::Equal(_) => {}
        }
    }

    let mut out = String::new();
    out.push_str(&format!(
        "--- {}\n",
        if is_new_file {
            "/dev/null".to_string()
        } else {
            format!("a/{path}")
        }
    ));
    out.push_str(&format!("+++ b/{path}\n"));

    // Group changed indices into hunks with `context_lines` padding.
    let mut change_ranges: Vec<(usize, usize)> = Vec::new();
    for (idx, op) in ops.iter().enumerate() {
        if !matches!(op, DiffOp::Equal(_)) {
            let start = idx.saturating_sub(context_lines);
            let end = (idx + context_lines + 1).min(ops.len());
            if let Some(last) = change_ranges.last_mut()
                && start <= last.1
            {
                last.1 = last.1.max(end);
            } else {
                change_ranges.push((start, end));
            }
        }
    }

    let total_hunks = change_ranges.len();
    for (hunk_start, hunk_end) in change_ranges {
        let mut old_line_no = 1usize;
        let mut new_line_no = 1usize;
        for op in ops.iter().take(hunk_start) {
            match op {
                DiffOp::Equal(_) => {
                    old_line_no += 1;
                    new_line_no += 1;
                }
                DiffOp::Remove(_) => old_line_no += 1,
                DiffOp::Add(_) => new_line_no += 1,
            }
        }

        let mut old_count = 0usize;
        let mut new_count = 0usize;
        for op in &ops[hunk_start..hunk_end] {
            match op {
                DiffOp::Equal(_) => {
                    old_count += 1;
                    new_count += 1;
                }
                DiffOp::Remove(_) => old_count += 1,
                DiffOp::Add(_) => new_count += 1,
            }
        }

        out.push_str(&format!(
            "@@ -{old_line_no},{old_count} +{new_line_no},{new_count} @@\n"
        ));
        for op in &ops[hunk_start..hunk_end] {
            match op {
                DiffOp::Equal(line) => {
                    out.push(' ');
                    out.push_str(line);
                    out.push('\n');
                }
                DiffOp::Remove(line) => {
                    out.push('-');
                    out.push_str(line);
                    out.push('\n');
                }
                DiffOp::Add(line) => {
                    out.push('+');
                    out.push_str(line);
                    out.push('\n');
                }
            }
        }
    }

    UnifiedDiffPreview {
        path: path.to_string(),
        is_new_file,
        unified_diff: out,
        stats: DiffStats {
            added_lines,
            removed_lines,
            total_hunks,
        },
    }
}

#[derive(Debug, Clone, Copy)]
enum DiffOp<'a> {
    Equal(&'a str),
    Remove(&'a str),
    Add(&'a str),
}

fn lcs_diff<'a>(old_lines: &[&'a str], new_lines: &[&'a str]) -> Vec<DiffOp<'a>> {
    let m = old_lines.len();
    let n = new_lines.len();
    let mut dp = vec![vec![0u32; n + 1]; m + 1];

    for i in (0..m).rev() {
        for j in (0..n).rev() {
            dp[i][j] = if old_lines[i] == new_lines[j] {
                dp[i + 1][j + 1] + 1
            } else {
                dp[i + 1][j].max(dp[i][j + 1])
            };
        }
    }

    let mut ops = Vec::with_capacity(m + n);
    let mut i = 0;
    let mut j = 0;
    while i < m && j < n {
        if old_lines[i] == new_lines[j] {
            ops.push(DiffOp::Equal(old_lines[i]));
            i += 1;
            j += 1;
        } else if dp[i + 1][j] >= dp[i][j + 1] {
            ops.push(DiffOp::Remove(old_lines[i]));
            i += 1;
        } else {
            ops.push(DiffOp::Add(new_lines[j]));
            j += 1;
        }
    }
    while i < m {
        ops.push(DiffOp::Remove(old_lines[i]));
        i += 1;
    }
    while j < n {
        ops.push(DiffOp::Add(new_lines[j]));
        j += 1;
    }
    ops
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn generates_unified_diff_with_stats() {
        let preview = compute_unified_diff(
            "src/config.toml",
            Some("mode = \"cloud\"\npii_mask = true\n"),
            "mode = \"air_gapped\"\npii_mask = true\naudit = true\n",
            2,
        );
        assert!(!preview.is_new_file);
        assert_eq!(preview.stats.removed_lines, 1);
        assert_eq!(preview.stats.added_lines, 2);
        assert!(preview.unified_diff.contains("-mode = \"cloud\""));
        assert!(preview.unified_diff.contains("+mode = \"air_gapped\""));
        assert!(preview.unified_diff.contains("+audit = true"));
    }
}
