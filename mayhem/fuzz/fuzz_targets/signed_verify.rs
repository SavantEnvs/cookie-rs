#![no_main]

use cookie::{Cookie, CookieJar, Key};
use libfuzzer_sys::fuzz_target;

// SignedJar::verify: base64 decode + HMAC-SHA256 check of an attacker-supplied cookie value, fixed key.
fuzz_target!(|data: &str| {
    let key = Key::derive_from(&[7u8; 64]);
    let jar = CookieJar::new();
    let _ = jar.signed(&key).verify(Cookie::new("n", data.to_string()));
});
