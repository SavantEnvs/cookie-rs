#![no_main]

use libfuzzer_sys::fuzz_target;

// Cookie::parse_encoded / split_parse_encoded: percent-decoding of name and value, and the encoded() round trip.
fuzz_target!(|data: &str| {
    if let Ok(c) = cookie::Cookie::parse_encoded(data) {
        let _ = c.encoded().to_string();
        let _ = c.encoded().stripped().to_string();
    }
    let _ = cookie::Cookie::split_parse_encoded(data).count();
});
