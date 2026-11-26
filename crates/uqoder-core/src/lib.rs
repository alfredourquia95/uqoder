//! Domain services shared by every uqoder frontend.
//!
//! The public document API uses UTF-8 byte offsets. Frontends must translate
//! their native text-selection offsets at the boundary.

mod document;
mod workspace;

pub use document::{Document, DocumentError, Edit};
pub use workspace::{Workspace, WorkspaceEntry, WorkspaceError};
