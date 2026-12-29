#![no_main]

use cookie::{Cookie, CookieJar, Key};
use libfuzzer_sys::fuzz_target;

// PrivateJar::decrypt: base64 decode + AES-GCM open of an attacker-supplied cookie value, fixed key.
fuzz_target!(|data: &str| {
    let key = Key::derive_from(&[7u8; 64]);
    let jar = CookieJar::new();
    let _ = jar.private(&key).decrypt(Cookie::new("n", data.to_string()));
});
