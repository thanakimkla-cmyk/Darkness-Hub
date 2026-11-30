use mlua::prelude::*;
fn main() -> LuaResult<()> {
    let args: Vec<String> = std::env::args().collect();
    let lua = Lua::new();
    lua.sandbox(false)?;
    let read = lua.create_function(|_, p: String| Ok(std::fs::read_to_string(&p).ok()))?;
    lua.globals().set("__read", read)?;
    let load = lua.create_function(|l, (src, name): (String, String)| {
        match l.load(&src).set_name(name).into_function() {
            Ok(f) => Ok((Some(f), None::<String>)),
            Err(e) => Ok((None, Some(e.to_string()))),
        }
    })?;
    lua.globals().set("loadstring", load)?;
    let mut ok = true;
    for p in &args[1..] {
        let src = std::fs::read_to_string(p).expect("read");
        match lua.load(&src).set_name(format!("@{p}")).exec() {
            Ok(_) => {}
            Err(e) => { println!("RUNTIME ERROR in {p}: {e}"); ok = false; }
        }
    }
    std::process::exit(if ok { 0 } else { 1 });
}
