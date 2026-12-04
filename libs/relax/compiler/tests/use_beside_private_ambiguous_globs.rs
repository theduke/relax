// `pub use package::package` imports the fn `package` from a module whose own private globs
// (`use super::*`, `use crate::other::*`) bring two different modules named `package` into the
// type namespace. That glob binding is ambiguous but private to the module, so the import cannot
// see it: rustc skips an inaccessible namespace before it reports an ambiguity (ident.rs
// `finalize_module_binding`), and the import binds the value namespace only.
#![allow(dead_code, unused_imports)]

mod other {
    pub mod package {
        pub struct Package;
    }
}

mod schema {
    mod package {
        use super::*;
        use crate::other::*;

        pub fn package() -> u32 {
            7
        }
    }

    pub use package::package;
}

#[test]
fn use_skips_inaccessible_ambiguous_namespace() {
    assert_eq!(schema::package(), 7);
}
