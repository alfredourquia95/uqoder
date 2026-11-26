use std::fs;
use std::io;
use std::path::{Path, PathBuf};

use thiserror::Error;

#[derive(Debug, Error)]
pub enum WorkspaceError {
    #[error("workspace root is not a directory: {0}")]
    NotDirectory(PathBuf),
    #[error("workspace path escapes the root: {0}")]
    OutsideRoot(PathBuf),
    #[error(transparent)]
    Io(#[from] io::Error),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkspaceEntry {
    pub name: String,
    pub path: PathBuf,
    pub is_directory: bool,
}

#[derive(Debug, Clone)]
pub struct Workspace {
    root: PathBuf,
}

impl Workspace {
    pub fn open(root: impl AsRef<Path>) -> Result<Self, WorkspaceError> {
        let root = root.as_ref().canonicalize()?;
        if !root.is_dir() {
            return Err(WorkspaceError::NotDirectory(root));
        }
        Ok(Self { root })
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    pub fn list(&self, relative: impl AsRef<Path>) -> Result<Vec<WorkspaceEntry>, WorkspaceError> {
        let directory = self.resolve(relative.as_ref())?;
        let mut entries = fs::read_dir(directory)?
            .map(|entry| {
                let entry = entry?;
                let file_type = entry.file_type()?;
                Ok(WorkspaceEntry {
                    name: entry.file_name().to_string_lossy().into_owned(),
                    path: entry.path(),
                    is_directory: file_type.is_dir(),
                })
            })
            .collect::<Result<Vec<_>, io::Error>>()?;
        entries.sort_by(|left, right| {
            right
                .is_directory
                .cmp(&left.is_directory)
                .then_with(|| left.name.to_lowercase().cmp(&right.name.to_lowercase()))
        });
        Ok(entries)
    }

    fn resolve(&self, relative: &Path) -> Result<PathBuf, WorkspaceError> {
        if relative.is_absolute() {
            return Err(WorkspaceError::OutsideRoot(relative.to_path_buf()));
        }
        let path = self.root.join(relative).canonicalize()?;
        if !path.starts_with(&self.root) {
            return Err(WorkspaceError::OutsideRoot(path));
        }
        Ok(path)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lists_directories_before_files() {
        let directory = tempfile::tempdir().unwrap();
        fs::create_dir(directory.path().join("src")).unwrap();
        fs::write(directory.path().join("README.md"), "uqoder").unwrap();
        let workspace = Workspace::open(directory.path()).unwrap();
        let entries = workspace.list("").unwrap();
        assert_eq!(entries[0].name, "src");
        assert!(entries[0].is_directory);
        assert_eq!(entries[1].name, "README.md");
    }

    #[test]
    fn rejects_absolute_paths() {
        let directory = tempfile::tempdir().unwrap();
        let workspace = Workspace::open(directory.path()).unwrap();
        assert!(matches!(
            workspace.list("/"),
            Err(WorkspaceError::OutsideRoot(_))
        ));
    }
}
