#!/bin/bash
# usage: run.sh <relax binary>: `relax check` of an edition 2024 crate that derives `unsafe fn`s
# whose bodies call unsafe fns outside an `unsafe` block, an unneeded `unsafe` block and a reference
# to a `static mut`, beside the same call written by hand. rustc warns `unsafe_op_in_unsafe_fn` for
# the hand-written one only: a proc macro's output is an external macro's, where neither it nor
# `unused_unsafe` nor `static_mut_refs` is reported (Relax warned the first two at the derive).
# Prints "proc_macro_unsafe_op_in_unsafe_fn: ok" or "...: FAILED" (exit 1).
H=$(cd "$(dirname "$0")" && pwd)
export RELAX_CACHE=off RELAX_STD=$H/../../std
R=$(cd "$H" && "$1" check puof-app 2>&1); rc=$?
W=$(echo "$R" | grep -c 'warning: ')
if [ $rc -eq 0 ] && echo "$R" | grep -q ", 0 errors$" && [ "$W" -eq 1 ] && echo "$R" | grep -q 'app/src/lib.rs:11:[0-9]*: warning: E0133: .*\[unsafe_op_in_unsafe_fn\]'; then echo "proc_macro_unsafe_op_in_unsafe_fn: ok"; else echo "$R" | grep -E ':[0-9]+:[0-9]+: |errors$|panicked'; echo "proc_macro_unsafe_op_in_unsafe_fn: FAILED"; exit 1; fi
