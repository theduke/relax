// An edition 2024 crate derives `unsafe fn`s whose bodies have unsafe calls outside an `unsafe`
// block, an unneeded `unsafe` block and a reference to a `static mut`. `unsafe_op_in_unsafe_fn`
// warns in edition 2024, but not in a proc macro's output: rustc's unsafety lints are not
// `report_in_external_macro`, and every proc macro expansion is external.
// The same call written here is the crate's own code and warns (run.sh expects that one only).

#[derive(puof_mac::Reader)]
pub struct Seven;

pub unsafe fn own(p: *const u32) -> u32 {
    p.read()
}

pub fn run() -> u32 {
    let x = 7;
    unsafe { Seven::read(&x) + (Seven::READ)(&x) + own(&x) }
}
