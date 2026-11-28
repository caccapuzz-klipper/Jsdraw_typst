//! jsdraw.wasm — a QuickJS engine exposed to Typst through wasm-minimal-protocol.
//!
//! One exported function, `run(prelude, code, input, opts)`:
//! * `prelude` — JS evaluated first (the jsdraw shim), file name `jsdraw-shim.js`
//! * `code`    — the user's figure code, file name `figure.js` (so error lines are the user's lines)
//! * `input`   — JSON, exposed as the global `input`
//! * `opts`    — JSON object `{ "max_steps": int, "memory_mb": int, ... }`, exposed as `__jsdraw_opts`
//!
//! It always returns CBOR (never a plugin error for JS failures), so Typst can format errors:
//! * `{"ok":true,"value":<value>,"steps":<interrupt ticks used>}` (1 tick ≈ 10k bytecode ops)
//! * `{"ok":false,"error":{"name","message","stack","file","line","column","limit"}}`
//!
//! The result value is serialized by Rust (not JSON.stringify): numbers travel as binary f64,
//! which avoids QuickJS's float→string conversion (the dominant cost for large figures).
//! Semantics follow JSON: NaN/±Infinity → null, undefined/functions/symbols in objects are skipped
//! (→ null inside arrays).
//!
//! After the user code runs, if the prelude defined a global function `__jsdraw_finish`,
//! the result is `__jsdraw_finish(completionValue)`, otherwise the completion value itself.

use std::cell::Cell;
use std::rc::Rc;

use rquickjs::context::EvalOptions;
use rquickjs::{CatchResultExt, CaughtError, Context, Ctx, Function, Object, Runtime, Type, Value};
use wasm_minimal_protocol::*;

initiate_protocol!();

const SHIM_FILE: &str = "jsdraw-shim.js";
const USER_FILE: &str = "figure.js";

#[derive(Default)]
struct ErrInfo {
    name: String,
    message: String,
    stack: String,
    file: String,
    line: i64,
    column: i64,
    limit: String,
}

// ------------------------------------------------------------------ CBOR writer
fn cbor_head(out: &mut Vec<u8>, major: u8, n: u64) {
    let m = major << 5;
    if n < 24 {
        out.push(m | n as u8);
    } else if n <= 0xff {
        out.push(m | 24);
        out.push(n as u8);
    } else if n <= 0xffff {
        out.push(m | 25);
        out.extend_from_slice(&(n as u16).to_be_bytes());
    } else if n <= 0xffff_ffff {
        out.push(m | 26);
        out.extend_from_slice(&(n as u32).to_be_bytes());
    } else {
        out.push(m | 27);
        out.extend_from_slice(&n.to_be_bytes());
    }
}
fn cbor_str(out: &mut Vec<u8>, s: &str) {
    cbor_head(out, 3, s.len() as u64);
    out.extend_from_slice(s.as_bytes());
}
fn cbor_int(out: &mut Vec<u8>, v: i64) {
    if v >= 0 {
        cbor_head(out, 0, v as u64);
    } else {
        cbor_head(out, 1, (-1 - v) as u64);
    }
}
fn cbor_null(out: &mut Vec<u8>) {
    out.push(0xf6);
}
fn cbor_bool(out: &mut Vec<u8>, b: bool) {
    out.push(if b { 0xf5 } else { 0xf4 });
}
fn cbor_f64(out: &mut Vec<u8>, v: f64) {
    if !v.is_finite() {
        return cbor_null(out);
    }
    out.push(0xfb);
    out.extend_from_slice(&v.to_be_bytes());
}

/// True for values JSON.stringify would drop from an object.
fn skipped(v: &Value) -> bool {
    matches!(v.type_of(), Type::Undefined | Type::Uninitialized | Type::Function | Type::Constructor | Type::Symbol)
}

/// Serialize a JS value as CBOR with JSON semantics.
fn write_value<'js>(ctx: &Ctx<'js>, v: &Value<'js>, out: &mut Vec<u8>, depth: u32) -> rquickjs::Result<()> {
    if depth > 200 {
        return Err(rquickjs::Exception::throw_range(ctx, "result is too deeply nested (or cyclic)"));
    }
    match v.type_of() {
        Type::Null | Type::Undefined | Type::Uninitialized => cbor_null(out),
        Type::Bool => cbor_bool(out, v.as_bool().unwrap_or(false)),
        Type::Int => cbor_int(out, v.as_int().unwrap_or(0) as i64),
        Type::Float => {
            let f = v.as_float().unwrap_or(f64::NAN);
            if f.is_finite() && f.fract() == 0.0 && f.abs() < 9.0e15 {
                cbor_int(out, f as i64)
            } else {
                cbor_f64(out, f)
            }
        }
        Type::String => {
            let s: String = v.as_string().map(|s| s.to_string()).transpose()?.unwrap_or_default();
            cbor_str(out, &s)
        }
        Type::Array => {
            let arr = v.as_array().expect("array");
            let n = arr.len();
            cbor_head(out, 4, n as u64);
            for i in 0..n {
                let item: Value = arr.get(i)?;
                if skipped(&item) {
                    cbor_null(out)
                } else {
                    write_value(ctx, &item, out, depth + 1)?
                }
            }
        }
        Type::Object | Type::Exception => {
            let obj = v.as_object().expect("object");
            let mut entries: Vec<(String, Value)> = Vec::new();
            for key in obj.keys::<String>() {
                let key = key?;
                let item: Value = obj.get(key.as_str())?;
                if !skipped(&item) {
                    entries.push((key, item));
                }
            }
            cbor_head(out, 5, entries.len() as u64);
            for (k, item) in entries {
                cbor_str(out, &k);
                write_value(ctx, &item, out, depth + 1)?;
            }
        }
        Type::BigInt => {
            let s = format!("{v:?}");
            cbor_str(out, &s)
        }
        _ => cbor_null(out),
    }
    Ok(())
}

fn error_cbor(e: &ErrInfo) -> Vec<u8> {
    let mut out = Vec::new();
    cbor_head(&mut out, 5, 2);
    cbor_str(&mut out, "ok");
    cbor_bool(&mut out, false);
    cbor_str(&mut out, "error");
    cbor_head(&mut out, 5, 7);
    for (k, v) in [("name", &e.name), ("message", &e.message), ("stack", &e.stack), ("file", &e.file), ("limit", &e.limit)] {
        cbor_str(&mut out, k);
        cbor_str(&mut out, v);
    }
    cbor_str(&mut out, "line");
    cbor_int(&mut out, e.line);
    cbor_str(&mut out, "column");
    cbor_int(&mut out, e.column);
    out
}

/// Find `file:line[:col]` for the first frame that mentions `file` in a QuickJS stack/message.
fn locate(text: &str, file: &str) -> Option<(i64, i64)> {
    let pat = format!("{file}:");
    let idx = text.find(&pat)?;
    let rest = &text[idx + pat.len()..];
    let mut nums = rest.split(|c: char| !c.is_ascii_digit());
    let line = nums.next()?.parse().ok()?;
    let col = rest
        .trim_start_matches(|c: char| c.is_ascii_digit())
        .strip_prefix(':')
        .and_then(|r| r.split(|c: char| !c.is_ascii_digit()).next())
        .and_then(|n| n.parse().ok())
        .unwrap_or(0);
    Some((line, col))
}

fn caught_to_info<'js>(ctx: &Ctx<'js>, err: CaughtError<'js>) -> ErrInfo {
    let mut info = ErrInfo::default();
    match err {
        CaughtError::Exception(ex) => {
            let obj: &Object = ex.as_object();
            info.name = obj.get::<_, String>("name").unwrap_or_else(|_| "Error".into());
            info.message = ex.message().unwrap_or_default();
            info.stack = ex.stack().unwrap_or_default();
            if let Ok(n) = obj.get::<_, i64>("lineNumber") {
                info.line = n;
            }
            if let Ok(n) = obj.get::<_, i64>("columnNumber") {
                info.column = n;
            }
            if let Ok(f) = obj.get::<_, String>("fileName") {
                info.file = f;
            }
        }
        CaughtError::Value(v) => {
            info.name = "Uncaught".into();
            info.message = ctx
                .json_stringify(v.clone())
                .ok()
                .flatten()
                .and_then(|s| s.to_string().ok())
                .unwrap_or_else(|| format!("{v:?}"));
        }
        CaughtError::Error(e) => {
            info.name = "EngineError".into();
            info.message = e.to_string();
        }
    }
    // Prefer the user's file location if it appears anywhere in the stack.
    let hay = format!("{}\n{}", info.stack, info.message);
    if let Some((l, c)) = locate(&hay, USER_FILE) {
        info.file = USER_FILE.into();
        info.line = l;
        info.column = c;
    } else if info.file.is_empty() {
        if let Some((l, c)) = locate(&hay, SHIM_FILE) {
            info.file = SHIM_FILE.into();
            info.line = l;
            info.column = c;
        }
    }
    info
}

fn opt_u64<'js>(opts: &Value<'js>, key: &str, default: u64) -> u64 {
    opts.as_object()
        .and_then(|o| o.get::<_, f64>(key).ok())
        .filter(|v| v.is_finite() && *v > 0.0)
        .map(|v| v as u64)
        .unwrap_or(default)
}

#[wasm_func]
pub fn run(prelude: &[u8], code: &[u8], input: &[u8], opts: &[u8]) -> Result<Vec<u8>, String> {
    let rt = Runtime::new().map_err(|e| format!("jsdraw: cannot create JS runtime: {e}"))?;
    let ctx = Context::full(&rt).map_err(|e| format!("jsdraw: cannot create JS context: {e}"))?;

    // Read limits first (needs a context to parse the JSON).
    let (max_steps, memory_mb) = ctx.with(|ctx| {
        let o = ctx.json_parse(opts.to_vec()).unwrap_or_else(|_| Value::new_undefined(ctx.clone()));
        (opt_u64(&o, "max_steps", 5_000), opt_u64(&o, "memory_mb", 512))
    });
    rt.set_memory_limit((memory_mb as usize).saturating_mul(1024 * 1024));

    // QuickJS calls the interrupt handler periodically (every ~10k bytecode ops).
    let interrupted = Rc::new(Cell::new(false));
    let ticks = Rc::new(Cell::new(0u64));
    {
        let flag = interrupted.clone();
        let ticks = ticks.clone();
        rt.set_interrupt_handler(Some(Box::new(move || {
            ticks.set(ticks.get() + 1);
            if ticks.get() > max_steps {
                flag.set(true);
                true
            } else {
                false
            }
        })));
    }

    let out = ctx.with(|ctx| -> Vec<u8> {
        let result: Result<Vec<u8>, CaughtError> = (|| {
            let g = ctx.globals();
            let input_v = ctx.json_parse(input.to_vec()).catch(&ctx)?;
            g.set("input", input_v).catch(&ctx)?;
            let opts_v = ctx.json_parse(opts.to_vec()).catch(&ctx)?;
            g.set("__jsdraw_opts", opts_v).catch(&ctx)?;

            if !prelude.is_empty() {
                let mut o = EvalOptions::default();
                o.strict = false;
                o.filename = Some(SHIM_FILE.into());
                ctx.eval_with_options::<(), _>(prelude.to_vec(), o).catch(&ctx)?;
            }

            let mut o = EvalOptions::default();
            o.strict = false;
            o.filename = Some(USER_FILE.into());
            let mut value: Value = ctx.eval_with_options(code.to_vec(), o).catch(&ctx)?;

            if let Ok(f) = g.get::<_, Function>("__jsdraw_finish") {
                value = f.call((value,)).catch(&ctx)?;
            }

            let mut out = Vec::with_capacity(1 << 16);
            cbor_head(&mut out, 5, 3);
            cbor_str(&mut out, "ok");
            cbor_bool(&mut out, true);
            cbor_str(&mut out, "value");
            if skipped(&value) {
                cbor_null(&mut out);
            } else {
                write_value(&ctx, &value, &mut out, 0).catch(&ctx)?;
            }
            cbor_str(&mut out, "steps");
            cbor_int(&mut out, ticks.get() as i64);
            Ok(out)
        })();
        match result {
            Ok(v) => v,
            Err(e) => {
                let mut info = caught_to_info(&ctx, e);
                if interrupted.get() {
                    info.limit = "steps".into();
                } else if info.message.contains("out of memory") {
                    info.limit = "memory".into();
                }
                error_cbor(&info)
            }
        }
    });
    Ok(out)
}
