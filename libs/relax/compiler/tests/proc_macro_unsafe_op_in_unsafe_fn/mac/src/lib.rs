use proc_macro::TokenStream;

/// `unsafe fn`s whose bodies call unsafe fns outside an `unsafe` block, as derives that predate
/// edition 2024 write them: an associated fn, and a fn in a const block. Beside them, an `unsafe`
/// block with nothing unsafe in it and a reference to a `static mut`.
#[proc_macro_derive(Reader)]
pub fn reader(_input: TokenStream) -> TokenStream {
    "impl Seven {
        pub unsafe fn read(p: *const u32) -> u32 { p.read() }
        pub const READ: &'static unsafe fn(*const u32) -> u32 = &const {
            unsafe fn read(p: *const u32) -> u32 { core::ptr::read(p) }
            read as unsafe fn(*const u32) -> u32
        };
        pub fn count() -> u32 {
            static mut COUNT: u32 = 0;
            let c: &u32 = unsafe { &COUNT };
            unsafe { *c }
        }
    }".parse().unwrap()
}
