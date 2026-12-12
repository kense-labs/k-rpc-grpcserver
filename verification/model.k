import std;
import rpc_grpcserver from "..";
import rpc_grpcserver.internal.server_h2;
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var n = 0;
    for length in 5 { for limit in 5 { for action in 5 { for malformed in 4 {
        var body = str(""); for j in length { body.push(75); }
        var clean = str(""); for j in 4 { clean.push(0); } clean.push(length as u8); clean.append(body);
        var packet = str(""); packet.push(if malformed == 1 { 1 as u8 } else { 0 as u8 });
        for j in 3 { packet.push(0); } packet.push(length as u8); packet.append(body);
        if malformed == 2 { packet.pop(); } if malformed == 3 { packet.push(0); }
        var c = rpc_grpcserver::Call { .. }; var x = str("a"); var y = str("b");
        let rc = rpc_grpcserver::bind_service(c, "/s/M", packet, limit, x);
        let ready = length <= limit && malformed == 0;
        var post = (rc == 0) == ready && (if ready { x[1..] == body[..] } else { x[..] == "a" });
        if action == 1 { let cancelled = rpc_grpcserver::cancel(c); post = post && cancelled == ready; }
        let status = if action == 2 { 14 } else { if action == 3 { -1 } else { if action == 4 { 17 } else { 0 } } };
        let ret = rpc_grpcserver::finish(c, body, status, y);
        let want = ready && action == 0 && true;
        let err = ready && action == 2;
        let phase = if !ready { 0 } else { if action == 1 { 3 } else { if want || err { 2 } else { 1 } } };
        post = post && c.phase == phase && (if want { y[1..] == clean[..] } else { y[..] == "b" }) && (!err || (ret == 0 && c.status == 14));
        law(n, want, ret == 0 && c.status == 0, post && check_prefix(n)); n += 1;
    } } } }
}
fn check_prefix(n: i64) -> bool {
    // Independent HPACK vectors generated with python-hpack. The final field is mandatory.
    let v61 = "\x83\x86\x41\x86\xa0\xe4\x1d\x13\x9d\x09\x44\x99\x62\xcb\x6a\x49\xa9\x2a\xfd\xc2\xbe\xdb\x6a\x49\xa9\x2e\xe2\xd9\xdc\xc4\x2b\x1c\x4b\x62\x0c\x7a\xbf\x5f\x8b\x1d\x75\xd0\x62\x0d\x26\x3d\x4c\x4d\x65\x64\x40\x82\x49\x7f\x86\x4d\x83\x35\x05\xb1\x1f";
    { let size = n % (v61.len + 1);
        var code: i64 = -1;
        let ok = server_h2::headers(v61[0..size], true, false, "/runtime.v1.RuntimeService/Version", code);
        if ok != (size == v61.len) || (ok && code != -1) { return false; }
    }
    return true;
}
