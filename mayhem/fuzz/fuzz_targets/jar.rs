#![no_main]

use cookie::prefix::{Host, Secure};
use cookie::{Cookie, CookieJar};
use libfuzzer_sys::fuzz_target;

// CookieJar state built from a parsed `Cookie:` header: add_original/add/remove, delta, iter, prefixed lookups.
fuzz_target!(|data: &str| {
    let mut jar = CookieJar::new();
    let mut names = Vec::new();
    for c in Cookie::split_parse(data).flatten() {
        let c = c.into_owned();
        names.push(c.name().to_string());
        jar.add_original(c);
    }
    for (i, n) in names.iter().enumerate() {
        let _ = jar.get(n);
        let _ = jar.prefixed(Secure).get(n);
        let _ = jar.prefixed(Host).get(n);
        if i % 2 == 0 {
            jar.remove(Cookie::from(n.clone()));
        } else {
            jar.prefixed_mut(Secure).add(Cookie::new(n.clone(), "v"));
        }
    }
    let _ = jar.delta().count();
    let _ = jar.iter().count();
});
