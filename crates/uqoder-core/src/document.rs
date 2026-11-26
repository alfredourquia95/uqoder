use std::ops::Range;

use ropey::Rope;
use thiserror::Error;

#[derive(Debug, Error, PartialEq, Eq)]
pub enum DocumentError {
    #[error("byte offset {offset} is outside a document of {len} bytes")]
    OutOfBounds { offset: usize, len: usize },
    #[error("invalid byte range {start}..{end}")]
    InvalidRange { start: usize, end: usize },
    #[error("byte offset {offset} is not a UTF-8 character boundary")]
    NotCharBoundary { offset: usize },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Edit {
    pub start_byte: usize,
    pub end_byte: usize,
    pub inserted_bytes: usize,
    pub revision: u64,
}

/// A UTF-8 text document backed by a rope.
///
/// The type is deliberately independent of Flutter, files and UI selection.
/// A single owner serializes mutations; readers receive an owned snapshot.
#[derive(Debug, Clone)]
pub struct Document {
    rope: Rope,
    revision: u64,
    dirty: bool,
}

impl Default for Document {
    fn default() -> Self {
        Self::new()
    }
}

impl Document {
    pub fn new() -> Self {
        Self::from_text("")
    }

    pub fn from_text(text: &str) -> Self {
        Self {
            rope: Rope::from_str(text),
            revision: 0,
            dirty: false,
        }
    }

    pub fn text(&self) -> String {
        self.rope.to_string()
    }

    pub fn len_bytes(&self) -> usize {
        self.rope.len_bytes()
    }

    pub fn is_empty(&self) -> bool {
        self.rope.len_bytes() == 0
    }

    pub fn len_lines(&self) -> usize {
        self.rope.len_lines()
    }

    pub fn line(&self, index: usize) -> Option<String> {
        self.rope.get_line(index).map(|line| line.to_string())
    }

    pub fn revision(&self) -> u64 {
        self.revision
    }

    pub fn is_dirty(&self) -> bool {
        self.dirty
    }

    pub fn mark_saved(&mut self) {
        self.dirty = false;
    }

    pub fn insert(&mut self, offset: usize, text: &str) -> Result<Edit, DocumentError> {
        self.replace(offset..offset, text)
    }

    pub fn delete(&mut self, range: Range<usize>) -> Result<Edit, DocumentError> {
        self.replace(range, "")
    }

    pub fn replace(&mut self, range: Range<usize>, text: &str) -> Result<Edit, DocumentError> {
        let start = range.start;
        let end = range.end;
        if start > end {
            return Err(DocumentError::InvalidRange { start, end });
        }
        let start_char = self.char_index(start)?;
        let end_char = self.char_index(end)?;

        if start == end && text.is_empty() {
            return Ok(Edit {
                start_byte: start,
                end_byte: end,
                inserted_bytes: 0,
                revision: self.revision,
            });
        }

        self.rope.remove(start_char..end_char);
        self.rope.insert(start_char, text);
        self.revision = self.revision.wrapping_add(1);
        self.dirty = true;

        Ok(Edit {
            start_byte: start,
            end_byte: end,
            inserted_bytes: text.len(),
            revision: self.revision,
        })
    }

    fn char_index(&self, offset: usize) -> Result<usize, DocumentError> {
        if offset > self.len_bytes() {
            return Err(DocumentError::OutOfBounds {
                offset,
                len: self.len_bytes(),
            });
        }
        let char_index = self
            .rope
            .try_byte_to_char(offset)
            .map_err(|_| DocumentError::NotCharBoundary { offset })?;
        if self.rope.char_to_byte(char_index) != offset {
            return Err(DocumentError::NotCharBoundary { offset });
        }
        Ok(char_index)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn empty_document_has_one_line() {
        let document = Document::new();
        assert!(document.is_empty());
        assert_eq!(document.len_lines(), 1);
        assert_eq!(document.revision(), 0);
        assert!(!document.is_dirty());
    }

    #[test]
    fn edits_use_utf8_byte_offsets() {
        let mut document = Document::from_text("a🦀c\n");
        let edit = document.insert(1, "λ").unwrap();
        assert_eq!(edit.start_byte, 1);
        assert_eq!(document.text(), "aλ🦀c\n");
        document.delete(1..3).unwrap();
        assert_eq!(document.text(), "a🦀c\n");
        document.replace(1..5, "rust").unwrap();
        assert_eq!(document.text(), "arustc\n");
        assert_eq!(document.revision(), 3);
    }

    #[test]
    fn rejects_invalid_ranges_and_boundaries() {
        let mut document = Document::from_text("🦀");
        assert_eq!(
            document.insert(1, "x"),
            Err(DocumentError::NotCharBoundary { offset: 1 })
        );
        assert_eq!(
            document.insert(5, "x"),
            Err(DocumentError::OutOfBounds { offset: 5, len: 4 })
        );
        assert_eq!(
            document.delete(3..1),
            Err(DocumentError::InvalidRange { start: 3, end: 1 })
        );
        assert_eq!(document.text(), "🦀");
        assert_eq!(document.revision(), 0);
    }

    #[test]
    fn save_state_is_explicit() {
        let mut document = Document::from_text("fn main() {}\n");
        assert!(!document.is_dirty());
        document.insert(0, "// uqoder\n").unwrap();
        assert!(document.is_dirty());
        document.mark_saved();
        assert!(!document.is_dirty());
    }
}
