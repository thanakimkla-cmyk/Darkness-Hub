use std::fs;
fn main() {
    let mut bad = 0;
    for p in std::env::args().skip(1) {
        let src = match fs::read_to_string(&p) { Ok(s) => s, Err(e) => { println!("READ FAIL {p}: {e}"); bad += 1; continue } };
        match full_moon::parse_fallible(&src, full_moon::LuaVersion::luau()).into_result() {
            Ok(_) => println!("OK   {p}"),
            Err(errs) => { bad += 1; for e in errs.iter().take(5) { println!("FAIL {p}: {e}"); } }
        }
    }
    std::process::exit(if bad > 0 { 1 } else { 0 });
}
