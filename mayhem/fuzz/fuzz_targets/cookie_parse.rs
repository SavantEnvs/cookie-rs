#![no_main]

use libfuzzer_sys::fuzz_target;

// Cookie::parse: a Set-Cookie / Cookie header value, plus the encoded() round trip and Expires date reading.
fuzz_target!(|data: &str| {
    if let Ok(c) = cookie::Cookie::parse(data) {
        let _ = c.encoded().to_string();
        let _ = c.encoded().stripped().to_string();
        let _ = c.expires_datetime();
        let _ = (c.name(), c.value(), c.path(), c.domain(), c.max_age(), c.same_site());
    }
});
