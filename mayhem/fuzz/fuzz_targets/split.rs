#![no_main]

use libfuzzer_sys::fuzz_target;

// Cookie::split_parse: a whole `Cookie:` request header.
fuzz_target!(|data: &str| {
    // Use `count()` to exhaust the iterator.
    let _ = cookie::Cookie::split_parse(data).count();
});
